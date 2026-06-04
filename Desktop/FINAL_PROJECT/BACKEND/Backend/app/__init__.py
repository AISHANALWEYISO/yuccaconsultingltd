
# from flask import Flask, send_from_directory
# from flask_cors import CORS
# from dotenv import load_dotenv
# import os
# import joblib
# from pathlib import Path
# import logging

# from app.extensions import db, jwt, migrate

# # Configure logging
# logging.basicConfig(level=logging.INFO)
# logger = logging.getLogger(__name__)

# load_dotenv()

# # ─────────────────────────────────────────────────────────────
# # GLOBAL MODEL VARIABLES (Accessible via app context)
# # ─────────────────────────────────────────────────────────────
# crop_model = None
# crop_scaler = None
# crop_label_encoder = None
# crop_feature_order = None


# def load_crop_model():
#     """Load crop prediction model artifacts at startup"""
#     global crop_model, crop_scaler, crop_label_encoder, crop_feature_order
    
#     try:
#         model_dir = Path(__file__).parent.parent / "model_artifacts"
        
#         if not model_dir.exists():
#             logger.warning(f"⚠️ Model directory not found: {model_dir}")
#             return False
        
#         crop_model = joblib.load(model_dir / "crop_model.pkl")
#         crop_scaler = joblib.load(model_dir / "scaler.pkl")
#         crop_label_encoder = joblib.load(model_dir / "label_encoder.pkl")
#         crop_feature_order = joblib.load(model_dir / "feature_order.pkl")
        
#         logger.info("✅ Crop prediction model loaded successfully")
#         logger.info(f"🌱 Supported crops: {crop_label_encoder.classes_.tolist()}")
#         return True
        
#     except FileNotFoundError as e:
#         logger.error(f"❌ Model file not found: {e}")
#     except Exception as e:
#         logger.error(f"❌ Failed to load crop model: {e}")
    
#     return False


# def create_app():
#     app = Flask(__name__, static_folder="static", static_url_path="/static")

#     # =========================
#     # CONFIGURATION
#     # =========================
#     app.config["SECRET_KEY"] = os.getenv("SECRET_KEY", "dev-secret-key")
#     app.config["JWT_SECRET_KEY"] = os.getenv("JWT_SECRET_KEY", "dev-jwt-key")

#     app.config["SQLALCHEMY_DATABASE_URI"] = os.getenv(
#         "DATABASE_URL",
#         "mysql+pymysql://root:@localhost/yucca_app"
#     )
#     app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

#     app.config["GMAIL_USER"] = os.getenv("GMAIL_USER")
#     app.config["GMAIL_APP_PASSWORD"] = os.getenv("GMAIL_APP_PASSWORD")

#     app.config["MTN_NUMBER"] = os.getenv("MTN_NUMBER", "0766753527")
#     app.config["AIRTEL_NUMBER"] = os.getenv("AIRTEL_NUMBER", "0750163604")

#     app.config["MAX_CONTENT_LENGTH"] = 16 * 1024 * 1024  # 16MB upload limit

#     # =========================
#     # EXTENSIONS INIT
#     # =========================
#     db.init_app(app)
#     jwt.init_app(app)
#     migrate.init_app(app, db)

#     # =========================
#     # LOAD CROP PREDICTION MODEL
#     # =========================
#     with app.app_context():
#         load_crop_model()

#     # =========================
#     # 🔥 CORS CONFIGURATION (FIXED FOR FLUTTER WEB) 🔥
#     # =========================
#     FLASK_ENV = os.getenv("FLASK_ENV", "development")
#     is_dev = FLASK_ENV == "development"

#     # Explicit origins for development (avoids "*" + credentials conflict)
#     if is_dev:
#         cors_origins = [
#             "http://localhost:55332",  # Flutter Web default Chrome port
#             "http://localhost:5000",   # Flask itself
#             "http://127.0.0.1:55332",
#             "http://127.0.0.1:5000",
#             "http://localhost:*",      # Wildcard ports for dev flexibility
#             "http://127.0.0.1:*",
#         ]
#         supports_credentials = False  # Must be False when using wildcard-like origins
#     else:
#         cors_origins = [
#             "https://your-production-domain.com",
#             "https://www.your-production-domain.com",
#         ]
#         supports_credentials = True

#     CORS(
#         app,
#         resources={
#             r"/api/*": {  # 🔑 Only apply CORS to API routes (more secure + avoids static file conflicts)
#                 "origins": cors_origins,
#                 "methods": ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
#                 "allow_headers": [
#                     "Content-Type", "Authorization", "X-Requested-With", "Accept",
#                 ],
#                 "supports_credentials": supports_credentials,
#                 "expose_headers": ["Content-Type", "Authorization"],
#             }
#         },
#         intercept_exceptions=False,  # 🔑 Set to False to avoid CORS interfering with error handlers
#     )

#     # =========================
#     # STATIC FILE ROUTES
#     # =========================
#     @app.route("/static/uploads/tips/<filename>")
#     def serve_tip_image(filename):
#         return send_from_directory("static/uploads/tips", filename)

#     @app.route("/static/uploads/diseases/<filename>")
#     def serve_disease_image(filename):
#         return send_from_directory("static/uploads/diseases", filename)

#     # =========================
#     # HEALTH CHECK ENDPOINT
#     # =========================
#     @app.route("/api/health")
#     def health_check():
#         """API health check with model status"""
#         model_status = "loaded" if crop_model is not None else "not_loaded"
#         return {
#             "status": "online",
#             "model": "crop_prediction",
#             "model_status": model_status,
#             "version": "1.0.0"
#         }

#     # =========================
#     # BLUEPRINT IMPORTS
#     # =========================
#     from app.controllers.user.auth_controller import auth_bp
#     from app.controllers.disease_controller import disease_bp
#     from app.controllers.tips.tips_controller import tips_bp
    
#     from app.controllers.user_controller import user_bp
#     from routes.weather_route import weather_bp
#     from routes.soilscanner_route import soil_bp
#     from app.controllers.market_controller import market_bp

#     # =========================
#     # BLUEPRINT REGISTRATION
#     # =========================
#     app.register_blueprint(auth_bp, url_prefix="/api/auth")
#     app.register_blueprint(user_bp, url_prefix="/api/user")
#     app.register_blueprint(disease_bp, url_prefix="/api/diseases")
#     app.register_blueprint(tips_bp, url_prefix="/api")
#     app.register_blueprint(market_bp, url_prefix="/api/market")
    
#     app.register_blueprint(weather_bp, url_prefix="/api")
#     app.register_blueprint(soil_bp, url_prefix="/api")

#     return app

from flask import Flask, send_from_directory, make_response, request
from flask_cors import CORS
from dotenv import load_dotenv
import os
import joblib
from pathlib import Path
import logging

from app.extensions import db, jwt, migrate

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

load_dotenv()

# ─────────────────────────────────────────────────────────────
# GLOBAL MODEL VARIABLES (Accessible via app context)
# ─────────────────────────────────────────────────────────────
crop_model = None
crop_scaler = None
crop_label_encoder = None
crop_feature_order = None


def load_crop_model():
    """Load crop prediction model artifacts at startup"""
    global crop_model, crop_scaler, crop_label_encoder, crop_feature_order
    
    try:
        model_dir = Path(__file__).parent.parent / "model_artifacts"
        
        if not model_dir.exists():
            logger.warning(f"⚠️ Model directory not found: {model_dir}")
            return False
        
        crop_model = joblib.load(model_dir / "crop_model.pkl")
        crop_scaler = joblib.load(model_dir / "scaler.pkl")
        crop_label_encoder = joblib.load(model_dir / "label_encoder.pkl")
        crop_feature_order = joblib.load(model_dir / "feature_order.pkl")
        
        logger.info("✅ Crop prediction model loaded successfully")
        logger.info(f"🌱 Supported crops: {crop_label_encoder.classes_.tolist()}")
        return True
        
    except FileNotFoundError as e:
        logger.error(f"❌ Model file not found: {e}")
    except Exception as e:
        logger.error(f"❌ Failed to load crop model: {e}")
    
    return False


def create_app():
    app = Flask(__name__, static_folder="static", static_url_path="/static")

    # =========================
    # CONFIGURATION
    # =========================
    app.config["SECRET_KEY"] = os.getenv("SECRET_KEY", "dev-secret-key")
    app.config["JWT_SECRET_KEY"] = os.getenv("JWT_SECRET_KEY", "dev-jwt-key")

    app.config["SQLALCHEMY_DATABASE_URI"] = os.getenv(
        "DATABASE_URL",
        "mysql+pymysql://root:@localhost/yucca_app"
    )
    app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

    app.config["GMAIL_USER"] = os.getenv("GMAIL_USER")
    app.config["GMAIL_APP_PASSWORD"] = os.getenv("GMAIL_APP_PASSWORD")

    app.config["MTN_NUMBER"] = os.getenv("MTN_NUMBER", "0766753527")
    app.config["AIRTEL_NUMBER"] = os.getenv("AIRTEL_NUMBER", "0750163604")

    app.config["MAX_CONTENT_LENGTH"] = 16 * 1024 * 1024  # 16MB upload limit

    # =========================
    # EXTENSIONS INIT
    # =========================
    db.init_app(app)
    jwt.init_app(app)
    migrate.init_app(app, db)

    # =========================
    # LOAD CROP PREDICTION MODEL
    # =========================
    with app.app_context():
        load_crop_model()

    # =========================
    # 🔥 CORS CONFIGURATION (FIXED) 🔥
    # =========================
    FLASK_ENV = os.getenv("FLASK_ENV", "development")
    is_dev = FLASK_ENV == "development"

    if is_dev:
        # ✅ UPDATED: Added port 65138 and other variants to prevent CORS errors
        cors_origins = [
            "http://localhost:53846",   # Previous Port
            "http://localhost:65138",   # ✅ NEW: Your current Flutter Web port
            "http://localhost:5001",    # Flask Port
            "http://127.0.0.1:53846",
            "http://127.0.0.1:65138",   # ✅ NEW: IP variant
            "http://127.0.0.1:5001",
            # Additional common dev ports
            "http://localhost:55332",
            "http://localhost:5000",
            "http://127.0.0.1:55332",
            "http://127.0.0.1:5000",
            # Fallback: allow localhost without port
            "http://localhost",
            "http://127.0.0.1",
        ]
        supports_credentials = False
    else:
        cors_origins = [
            "https://your-production-domain.com",
            "https://www.your-production-domain.com",
        ]
        supports_credentials = True

    CORS(
        app,
        resources={
            r"/api/*": {
                "origins": cors_origins,
                "methods": ["GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
                "allow_headers": [
                    "Content-Type", "Authorization", "X-Requested-With", "Accept",
                ],
                "supports_credentials": supports_credentials,
                "expose_headers": ["Content-Type", "Authorization"],
                "send_wildcard": False,
                "automatic_options": True,
            }
        },
        intercept_exceptions=False,
    )

    # =========================
    # 🛡️ GLOBAL OPTIONS HANDLER (Fallback for preflight)
    # =========================
    @app.route('/api/<path:path>', methods=['OPTIONS'])
    def global_options_handler(path):
        """Catch-all OPTIONS handler for API preflight requests"""
        response = make_response('', 200)
        origin = request.headers.get('Origin', '*')
        response.headers.add('Access-Control-Allow-Origin', origin)
        response.headers.add('Access-Control-Allow-Headers', 
                           'Content-Type,Authorization,X-Requested-With,Accept')
        response.headers.add('Access-Control-Allow-Methods', 
                           'GET,POST,PUT,PATCH,DELETE,OPTIONS')
        response.headers.add('Access-Control-Max-Age', '86400')  # Cache preflight for 24h
        return response

    # =========================
    # STATIC FILE ROUTES
    # =========================
    @app.route("/static/uploads/tips/<filename>")
    def serve_tip_image(filename):
        return send_from_directory("static/uploads/tips", filename)

    @app.route("/static/uploads/diseases/<filename>")
    def serve_disease_image(filename):
        return send_from_directory("static/uploads/diseases", filename)

    # =========================
    # HEALTH CHECK ENDPOINT
    # =========================
    @app.route("/api/health")
    def health_check():
        """API health check with model status"""
        model_status = "loaded" if crop_model is not None else "not_loaded"
        return {
            "status": "online",
            "model": "crop_prediction",
            "model_status": model_status,
            "version": "1.0.0"
        }

    # =========================
    # BLUEPRINT IMPORTS
    # =========================
    from app.controllers.user.auth_controller import auth_bp
    from app.controllers.disease_controller import disease_bp
    from app.controllers.tips.tips_controller import tips_bp
    from app.controllers.user_controller import user_bp
    from routes.weather_route import weather_bp
    from routes.soilscanner_route import soil_bp
    from app.controllers.market_controller import market_bp

    # =========================
    # BLUEPRINT REGISTRATION
    # =========================
    app.register_blueprint(auth_bp, url_prefix="/api/auth")
    app.register_blueprint(user_bp, url_prefix="/api/user")
    app.register_blueprint(disease_bp, url_prefix="/api/diseases")
    app.register_blueprint(tips_bp, url_prefix="/api")
    app.register_blueprint(market_bp, url_prefix="/api/market")
    app.register_blueprint(weather_bp, url_prefix="/api")
    app.register_blueprint(soil_bp, url_prefix="/api")

    return app