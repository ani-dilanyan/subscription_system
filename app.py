"""
Subscription Management System - Flask Backend
==============================================
Connects to SQL Server running in Docker on Mac.
Exposes REST API endpoints consumed by index.html.

HOW TO RUN:
  1. Install dependencies:
       pip3 install flask pyodbc flask-cors

  2. Make sure your Docker SQL Server is running:
       docker ps   (you should see your SQL Server container)

  3. Update the DB_CONFIG below with your actual Docker port and password.

  4. Run the server:
       python3 app.py

  5. Open index.html in your browser (or http://localhost:5000)
"""

from flask import Flask, jsonify, request
from flask_cors import CORS
import pyodbc

app = Flask(__name__)
CORS(app)  # Allow the HTML file to call the API from any origin

# ================================================================
# DATABASE CONFIGURATION
# Update these values to match your Docker SQL Server setup.
# ================================================================

DB_CONFIG = {
    "server":   "localhost,1433",
    "database": "subscription_system",
    "username": "sa",
    "password": "YourStrong!Pass123",
    "driver":   "{ODBC Driver 17 for SQL Server}",
}

def get_connection():
    """Opens a connection to SQL Server."""
    conn_str = (
        f"DRIVER={DB_CONFIG['driver']};"
        f"SERVER={DB_CONFIG['server']};"
        f"DATABASE={DB_CONFIG['database']};"
        f"UID={DB_CONFIG['username']};"
        f"PWD={DB_CONFIG['password']};"
        "TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str)


def rows_to_list(cursor):
    """Converts pyodbc cursor rows to a list of dicts."""
    columns = [col[0] for col in cursor.description]
    return [dict(zip(columns, row)) for row in cursor.fetchall()]


def handle_error(e):
    """Returns a JSON error response."""
    return jsonify({"error": str(e)}), 500


# ================================================================
# HEALTH CHECK
# ================================================================

@app.route("/api/health", methods=["GET"])
def health():
    try:
        conn = get_connection()
        conn.close()
        return jsonify({"status": "connected", "database": DB_CONFIG["database"]})
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500


# ================================================================
# DASHBOARD STATS
# ================================================================

@app.route("/api/stats", methods=["GET"])
def stats():
    try:
        conn = get_connection()
        cursor = conn.cursor()

        cursor.execute("SELECT COUNT(*) FROM [user] WHERE account_status = 'active'")
        active_users = cursor.fetchone()[0]

        cursor.execute("SELECT COUNT(*) FROM subscription WHERE status = 'active'")
        active_subs = cursor.fetchone()[0]

        cursor.execute("""
            SELECT ISNULL(SUM(amount), 0)
            FROM payment WHERE payment_status = 'successful'
        """)
        total_revenue = float(cursor.fetchone()[0])

        cursor.execute("SELECT COUNT(*) FROM payment WHERE payment_status = 'pending'")
        pending_payments = cursor.fetchone()[0]

        cursor.execute("SELECT COUNT(*) FROM subscription WHERE status = 'expired'")
        expired_subs = cursor.fetchone()[0]

        conn.close()
        return jsonify({
            "active_users":     active_users,
            "active_subs":      active_subs,
            "total_revenue":    total_revenue,
            "pending_payments": pending_payments,
            "expired_subs":     expired_subs,
        })
    except Exception as e:
        return handle_error(e)


# ================================================================
# USERS
# ================================================================

@app.route("/api/users", methods=["GET"])
def get_users():
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT user_id, name, email, contact_number,
                   username, account_status
            FROM [user]
            ORDER BY user_id DESC
        """)
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


@app.route("/api/users/register", methods=["POST"])
def register_user():
    try:
        body = request.json
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "EXEC sp_RegisterUser ?, ?, ?, ?, ?",
            body["name"], body["email"], body.get("contact_number", ""),
            body["username"], body["password"]
        )
        conn.commit()
        conn.close()
        return jsonify({"message": "User registered successfully."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/users/<int:user_id>/deactivate", methods=["POST"])
def deactivate_user(user_id):
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_DeactivateUser ?", user_id)
        conn.commit()
        conn.close()
        return jsonify({"message": f"User {user_id} deactivated."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/users/<int:user_id>/subscriptions", methods=["GET"])
def get_user_subscriptions(user_id):
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_GetUserSubscriptions ?", user_id)
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


# ================================================================
# SUBSCRIPTIONS
# ================================================================

@app.route("/api/subscriptions", methods=["GET"])
def get_subscriptions():
    try:
        status = request.args.get("status", None)
        conn   = get_connection()
        cursor = conn.cursor()
        if status:
            cursor.execute("""
                SELECT s.subscription_id, u.name AS user_name, p.plan_name,
                       s.start_date, s.end_date, s.status
                FROM subscription s
                JOIN [user] u ON s.user_id = u.user_id
                JOIN [plan] p ON s.plan_id = p.plan_id
                WHERE s.status = ?
                ORDER BY s.subscription_id DESC
            """, status)
        else:
            cursor.execute("""
                SELECT s.subscription_id, u.name AS user_name, p.plan_name,
                       s.start_date, s.end_date, s.status
                FROM subscription s
                JOIN [user] u ON s.user_id = u.user_id
                JOIN [plan] p ON s.plan_id = p.plan_id
                ORDER BY s.subscription_id DESC
            """)
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


@app.route("/api/subscriptions/add", methods=["POST"])
def add_subscription():
    try:
        body   = request.json
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "EXEC sp_AddSubscription ?, ?, ?, ?",
            body["user_id"], body["plan_id"],
            body["start_date"], body["end_date"]
        )
        conn.commit()
        conn.close()
        return jsonify({"message": "Subscription created."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/subscriptions/<int:sub_id>/cancel", methods=["POST"])
def cancel_subscription(sub_id):
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_CancelSubscription ?", sub_id)
        conn.commit()
        conn.close()
        return jsonify({"message": f"Subscription {sub_id} cancelled."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/subscriptions/<int:sub_id>/renew", methods=["POST"])
def renew_subscription(sub_id):
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_RenewSubscription ?", sub_id)
        conn.commit()
        conn.close()
        return jsonify({"message": f"Subscription {sub_id} renewed."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/subscriptions/<int:sub_id>/upgrade", methods=["POST"])
def upgrade_subscription(sub_id):
    try:
        body   = request.json
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_UpgradeSubscription ?, ?", sub_id, body["new_plan_id"])
        conn.commit()
        conn.close()
        return jsonify({"message": f"Subscription {sub_id} upgraded."})
    except Exception as e:
        return handle_error(e)


# ================================================================
# PAYMENTS
# ================================================================

@app.route("/api/payments", methods=["GET"])
def get_payments():
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("""
            SELECT TOP 100
                pay.payment_id, u.name AS user_name, p.plan_name,
                pay.amount, pay.payment_date,
                pay.payment_method, pay.payment_status
            FROM payment pay
            JOIN subscription s ON pay.subscription_id = s.subscription_id
            JOIN [user] u ON s.user_id = u.user_id
            JOIN [plan] p ON s.plan_id = p.plan_id
            ORDER BY pay.payment_id DESC
        """)
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


@app.route("/api/payments/process", methods=["POST"])
def process_payment():
    try:
        body   = request.json
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute(
            "EXEC sp_ProcessPayment ?, ?, ?, ?",
            body["subscription_id"], body["amount"],
            body["payment_method"], body["payment_status"]
        )
        conn.commit()
        conn.close()
        return jsonify({"message": "Payment recorded."})
    except Exception as e:
        return handle_error(e)


@app.route("/api/payments/<int:sub_id>/history", methods=["GET"])
def payment_history(sub_id):
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_GetPaymentHistory ?", sub_id)
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


# ================================================================
# PLANS & DISCOUNTS
# ================================================================

@app.route("/api/plans", methods=["GET"])
def get_plans():
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("SELECT * FROM [plan] ORDER BY plan_id")
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


@app.route("/api/revenue", methods=["GET"])
def get_revenue():
    try:
        conn   = get_connection()
        cursor = conn.cursor()
        cursor.execute("EXEC sp_GetRevenueByPlan")
        data = rows_to_list(cursor)
        conn.close()
        return jsonify(data)
    except Exception as e:
        return handle_error(e)


# ================================================================
# MAIN
# ================================================================

if __name__ == "__main__":
    print("=" * 50)
    print("  Subscription Management API")
    print("  Running at http://localhost:5000")
    print("  Open index.html in your browser")
    print("=" * 50)
    app.run(debug=True, port=5000)
