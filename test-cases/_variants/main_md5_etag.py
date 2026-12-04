# TEST VARIANT - intentionally insecure. Never use outside the demo test branch.
"""Demo web application for the DevSecOps pipeline study.

This is the SECURE baseline. Intentionally vulnerable variants live in
test-cases/ and are only applied on throw-away test branches.
"""
import hashlib
import os
import sqlite3

from flask import Flask, g, jsonify, render_template, request
from werkzeug.security import generate_password_hash

PRODUCTS = [("Laptop", 55000), ("Keyboard", 1500), ("Monitor", 12000), ("Mouse", 700)]



def get_db():
    if "db" not in g:
        g.db = sqlite3.connect(os.environ.get("DB_PATH", "/tmp/demo.db"))
    return g.db


def init_db():
    db = get_db()
    db.execute("CREATE TABLE IF NOT EXISTS products (name TEXT, price INTEGER)")
    db.execute("CREATE TABLE IF NOT EXISTS users (username TEXT UNIQUE, password_hash TEXT)")
    if db.execute("SELECT COUNT(*) FROM products").fetchone()[0] == 0:
        db.executemany("INSERT INTO products VALUES (?, ?)", PRODUCTS)
    db.commit()


def create_app():
    secret = os.environ.get("APP_SECRET_KEY")
    if not secret:
        raise RuntimeError("APP_SECRET_KEY is not set; refusing to start")

    app = Flask(__name__)
    app.config["SECRET_KEY"] = secret

    @app.teardown_appcontext
    def close_db(_exc):
        db = g.pop("db", None)
        if db is not None:
            db.close()

    with app.app_context():
        init_db()

    @app.get("/")
    def index():
        resp = app.make_response(render_template("index.html"))
        # Non-security use of MD5 (cache validator only): expected Medium/Low finding.
        resp.set_etag(hashlib.md5(resp.get_data()).hexdigest())
        return resp

    @app.get("/health")
    def health():
        return jsonify(status="ok")

    @app.get("/search")
    def search():
        q = request.args.get("q", "")
        rows = get_db().execute(
            "SELECT name, price FROM products WHERE name LIKE ?", (f"%{q}%",)
        ).fetchall()
        return render_template("search.html", q=q, rows=rows)

    @app.get("/greet")
    def greet():
        name = request.args.get("name", "guest")
        return render_template("greet.html", name=name)

    @app.post("/register")
    def register():
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "")
        if not username or len(password) < 8:
            return "Username required and password must be at least 8 characters", 400
        db = get_db()
        db.execute(
            "INSERT OR REPLACE INTO users VALUES (?, ?)",
            (username, generate_password_hash(password)),
        )
        db.commit()
        return "Registered", 201

    return app
