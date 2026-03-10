import io
import torch
import torch.nn as nn
from PIL import Image, UnidentifiedImageError
from flask import Flask, request, jsonify
from torchvision import transforms, models
from flask_cors import CORS

app = Flask(__name__)
CORS(app)

# Minimum confidence to accept a prediction; below this → "uncertain"
CONF_THRESHOLD = 0.75

LETTERS = ["A","B","C","D","E","F","G","H","J","L","N","O","P","R","S","U","V"]
FLIPPABLE_LETTERS = ["B","C","D","E","F","G","J","L","P","R","S"]

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

transform = transforms.Compose([
    transforms.Grayscale(1),
    transforms.Resize((224, 224)),
    transforms.ToTensor(),
    transforms.Normalize([0.5], [0.5])
])


def load_model(path, num_classes):
    """Load a ResNet-18 model adapted for single-channel input."""
    model = models.resnet18(weights=None)          # don't re-download ImageNet weights
    model.conv1 = nn.Conv2d(1, 64, 7, 2, 3, bias=False)
    model.fc = nn.Linear(model.fc.in_features, num_classes)
    # weights_only=False required because the file stores a full state_dict (not raw tensors)
    state = torch.load(path, map_location=device, weights_only=False)
    model.load_state_dict(state)
    model.eval()
    return model.to(device)


# Load models at startup; exit with a clear message if files are missing
try:
    correct_model = load_model("letters_model.pth", len(LETTERS))
    flipped_model = load_model("fliped_letters_model.pth", len(FLIPPABLE_LETTERS))
except FileNotFoundError as e:
    raise SystemExit(f"[STARTUP ERROR] Model file not found: {e}") from e
except Exception as e:
    raise SystemExit(f"[STARTUP ERROR] Failed to load model: {e}") from e


def predict(model, image_tensor, classes):
    """Return (predicted_label, confidence_float)."""
    with torch.no_grad():
        out = model(image_tensor)
        probs = torch.softmax(out, dim=1)
        conf, idx = torch.max(probs, 1)
    return classes[idx.item()], conf.item()


@app.route("/predict", methods=["POST"])
def predict_letter():
    # ── Validate image field ──────────────────────────────────────────────────
    if "image" not in request.files:
        return jsonify({"error": "Image file is required (field: 'image')"}), 400

    file = request.files["image"]

    # ── Validate expected_letter ──────────────────────────────────────────────
    expected_letter = request.form.get("expected_letter", "").upper()
    if expected_letter not in LETTERS:
        return jsonify({"error": f"Invalid expected_letter '{expected_letter}'. Allowed: {LETTERS}"}), 400

    # ── Decode & preprocess image ─────────────────────────────────────────────
    try:
        img = Image.open(io.BytesIO(file.read())).convert("L")
        img_tensor = transform(img).unsqueeze(0).to(device)
    except UnidentifiedImageError:
        return jsonify({"error": "Could not decode image. Make sure it is a valid image file."}), 422
    except Exception as e:
        return jsonify({"error": f"Image processing failed: {str(e)}"}), 500

    # ── Run inference ─────────────────────────────────────────────────────────
    try:
        pred_letter, conf = predict(correct_model, img_tensor, LETTERS)
    except Exception as e:
        return jsonify({"error": f"Model inference failed: {str(e)}"}), 500

    # ── Apply confidence threshold ────────────────────────────────────────────
    if conf < CONF_THRESHOLD:
        return jsonify({
            "expected": expected_letter,
            "predicted": pred_letter,
            "status": "uncertain – please try again",
            "orientation": "unknown",
            "confidence": round(conf * 100, 2)
        })

    # ── Correct prediction ────────────────────────────────────────────────────
    if pred_letter == expected_letter:
        return jsonify({
            "expected": expected_letter,
            "predicted": pred_letter,
            "status": "correct",
            "orientation": "normal",
            "confidence": round(conf * 100, 2)
        })

    # ── Check for mirror/flip (dyslexic reversal) ─────────────────────────────
    if expected_letter in FLIPPABLE_LETTERS:
        try:
            flip_pred, flip_conf = predict(flipped_model, img_tensor, FLIPPABLE_LETTERS)
        except Exception as e:
            return jsonify({"error": f"Flip model inference failed: {str(e)}"}), 500

        if flip_pred == expected_letter and flip_conf >= CONF_THRESHOLD:
            return jsonify({
                "expected": expected_letter,
                "predicted": flip_pred,
                "status": "correct but flipped",
                "orientation": "flipped",
                "confidence": round(flip_conf * 100, 2)
            })

    # ── Incorrect ─────────────────────────────────────────────────────────────
    return jsonify({
        "expected": expected_letter,
        "predicted": pred_letter,
        "status": "incorrect – try again",
        "orientation": "unknown",
        "confidence": round(conf * 100, 2)
    })


if __name__ == "__main__":
    # host='0.0.0.0' makes the server reachable from other devices (e.g. the Flutter app on a phone)
    app.run(debug=False, host="0.0.0.0", port=5001)
