from flask import Flask, jsonify

app = Flask(__name__)

@app.route("/")
def home():
    return jsonify({
        "application": "Motor Insurance",
        "message": "Motor Insurance Application is running successfully",
        "version": "1.0"
    })

@app.route("/health")
def health():
    return jsonify({
        "status": "UP"
    }), 200

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
