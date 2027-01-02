
import os
import pymysql
from flask import Flask, jsonify

app = Flask(__name__)


def get_db_connection():
    return pymysql.connect(
        host=os.environ["DB_HOST"],
        port=int(os.getenv("DB_PORT", "3306")),
        user=os.environ["DB_USER"],
        password=os.environ["DB_PASSWORD"],
        database=os.getenv("DB_NAME", "motor_insurance"),
        cursorclass=pymysql.cursors.DictCursor,
        connect_timeout=5
    )


@app.route("/")
def home():
    return jsonify({
        "application": "Motor Insurance",
        "message": "Motor Insurance Application is running successfully",
        "version": "1.0"
    })


@app.route("/health")
def health():
    return jsonify({"status": "UP"}), 200


@app.route("/db-health")
def db_health():
    try:
        connection = get_db_connection()
        connection.close()
        return jsonify({"database": "Connected"}), 200
    except Exception:
        return jsonify({"database": "Connection failed"}), 500


@app.route("/customers")
def customers():
    try:
        connection = get_db_connection()
        with connection.cursor() as cursor:
            cursor.execute("""
                SELECT customer_id, full_name, email, phone, address
                FROM customers
            """)
            records = cursor.fetchall()
        connection.close()
        return jsonify(records), 200
    except Exception:
        return jsonify({"error": "Unable to fetch customers"}), 500


@app.route("/policies")
def policies():
    try:
        connection = get_db_connection()
        with connection.cursor() as cursor:
            cursor.execute("""
                SELECT
                    c.full_name,
                    c.email,
                    p.policy_id,
                    p.vehicle_number,
                    p.vehicle_type,
                    p.premium_amount,
                    p.policy_status
                FROM customers c
                JOIN policies p
                ON c.customer_id = p.customer_id
            """)
            records = cursor.fetchall()
        connection.close()
        return jsonify(records), 200
    except Exception:
        return jsonify({"error": "Unable to fetch policies"}), 500
