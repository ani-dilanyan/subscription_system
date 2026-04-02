# Subscription Management System — Web Interface
## Setup Guide (Mac + Docker + DBeaver)

---

## What you get
- `app.py`    — Python Flask backend (REST API → SQL Server in Docker)
- `index.html` — Web dashboard (open in any browser)

---

## Step 1 — Check your Docker SQL Server is running

Open Terminal and run:
```bash
docker ps
```
You should see your SQL Server container. Note the port it is mapped to (usually 1433).

If it is not running, start it:
```bash
docker start <your-container-name>
```

---

## Step 2 — Install the ODBC driver for SQL Server on Mac

If you have not done this already:
```bash
brew install microsoft/mssql-release/msodbcsql17
```

If you do not have Homebrew:
```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

---

## Step 3 — Install Python dependencies

```bash
pip3 install flask pyodbc flask-cors
```

---

## Step 4 — Configure your database password

Open `app.py` in any text editor and update this section:

```python
DB_CONFIG = {
    "server":   "localhost,1433",          # change port if yours is different
    "database": "subscription_system",
    "username": "sa",
    "password": "YourStrong@Passw0rd",     # <-- change this to your SA password
    "driver":   "{ODBC Driver 17 for SQL Server}",
}
```

Your SA password is the one you set when you first ran the Docker container.
To check your Docker run command:
```bash
docker inspect <container-name> | grep -i password
```

---

## Step 5 — Run the backend

```bash
cd /path/to/subscription_app
python3 app.py
```

You should see:
```
==================================================
  Subscription Management API
  Running at http://localhost:5000
  Open index.html in your browser
==================================================
```

---

## Step 6 — Open the dashboard

Open `index.html` in your browser:
```bash
open index.html
```

Or drag the file into Chrome/Safari/Firefox.

The green dot in the bottom-left of the sidebar confirms the API is connected to your database.

---

## What the dashboard can do

| Section       | Features                                                      |
|---------------|---------------------------------------------------------------|
| Dashboard     | Live stats: active users, revenue, subscriptions by status    |
| Users         | Register new users, search/filter, deactivate accounts        |
| Subscriptions | Create, cancel, renew, upgrade subscriptions with filters     |
| Payments      | Process payments, view full payment history                   |
| Plans         | Browse all available subscription plans                       |
| Revenue       | Revenue report per plan with visual bar chart                 |

---

## Troubleshooting

**"Connection refused" / red dot in sidebar**
- Make sure `python3 app.py` is running in your terminal
- Make sure Docker SQL Server container is running (`docker ps`)
- Check the password in `app.py` matches your SA password

**"Login failed for user sa"**
- Your SA password in `app.py` is wrong
- Check SQL Server Auth is enabled on your Docker container

**"Data source name not found" / ODBC error**
- Run: `brew install microsoft/mssql-release/msodbcsql17`
- Then try again

**CORS errors in browser console**
- Make sure you installed `flask-cors`: `pip3 install flask-cors`
- Make sure you are opening `index.html` as a file, not from another server
