# import os
# import uuid
# from flask import Blueprint, request, jsonify
# from sqlalchemy import select
# from sqlalchemy.exc import SQLAlchemyError
# from flask_jwt_extended import jwt_required
# from werkzeug.utils import secure_filename
# from app.extensions import db
# from app.models.tips import Tip

# tips_bp = Blueprint('tips', __name__)

# ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'webp'}
# UPLOAD_FOLDER = 'static/uploads/tips'

# def allowed_file(filename):
#     return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

# @tips_bp.route('/', methods=['GET'])
# def get_all_tips():
#     try:
#         category = request.args.get('category')
#         stmt = select(Tip)
        
#         if category and category.lower() != 'all':
#             stmt = stmt.where(Tip.category == category)
            
#         stmt = stmt.order_by(Tip.created_at.desc())
#         tips = db.session.scalars(stmt).all()
        
#         return jsonify({'success': True, 'data': [tip.to_dict() for tip in tips]}), 200
#     except Exception as e:
#         return jsonify({'success': False, 'message': 'Failed to fetch tips', 'error': str(e)}), 500

# @tips_bp.route('/<int:tip_id>', methods=['GET'])
# def get_tip(tip_id):
#     try:
#         tip = db.session.get(Tip, tip_id)
#         if not tip:
#             return jsonify({'success': False, 'message': 'Tip not found'}), 404
#         return jsonify({'success': True, 'data': tip.to_dict()}), 200
#     except Exception as e:
#         return jsonify({'success': False, 'message': 'Failed to fetch tip', 'error': str(e)}), 500

# @tips_bp.route('/', methods=['POST'])
# @jwt_required()
# def create_tip():
#     try:
#         if request.files:
#             title = request.form.get('title', '').strip()
#             content = request.form.get('content', '').strip()
#             category = request.form.get('category', 'General')
#             file = request.files.get('image')
            
#             if not title or not content:
#                 return jsonify({'success': False, 'message': 'Title and content are required'}), 400
            
#             image_url = None
#             if file and file.filename and allowed_file(file.filename):
#                 ext = file.filename.rsplit('.', 1)[1].lower()
#                 filename = f"{uuid.uuid4().hex}.{ext}"
#                 os.makedirs(UPLOAD_FOLDER, exist_ok=True)
#                 filepath = os.path.join(UPLOAD_FOLDER, filename)
#                 file.save(filepath)
#                 image_url = f"/static/uploads/tips/{filename}"
            
#             tip = Tip(title=title, content=content, category=category, image_url=image_url)
#         else:
#             data = request.get_json()
#             if not data:
#                 return jsonify({'success': False, 'message': 'Request body must be JSON'}), 400
                
#             title = data.get('title', '').strip()
#             content = data.get('content', '').strip()
            
#             if not title or not content:
#                 return jsonify({'success': False, 'message': 'Title and content are required'}), 400

#             tip = Tip(
#                 title=title,
#                 content=content,
#                 category=data.get('category', 'General'),
#                 image_url=data.get('image_url')
#             )
        
#         db.session.add(tip)
#         db.session.commit()
        
#         return jsonify({'success': True, 'message': 'Tip created successfully', 'data': tip.to_dict()}), 201
        
#     except SQLAlchemyError as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Database error', 'error': str(e)}), 500
#     except Exception as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Unexpected error', 'error': str(e)}), 500

# @tips_bp.route('/<int:tip_id>', methods=['PUT'])
# @jwt_required()
# def update_tip(tip_id):
#     try:
#         tip = db.session.get(Tip, tip_id)
#         if not tip:
#             return jsonify({'success': False, 'message': 'Tip not found'}), 404

#         if request.files:
#             file = request.files.get('image')
#             title = request.form.get('title')
#             content = request.form.get('content')
#             category = request.form.get('category')
            
#             if title: tip.title = title.strip()
#             if content: tip.content = content.strip()
#             if category: tip.category = category
            
#             if file and file.filename and allowed_file(file.filename):
#                 if tip.image_url:
#                     old_filename = tip.image_url.split('/')[-1]
#                     old_path = os.path.join(UPLOAD_FOLDER, old_filename)
#                     if os.path.exists(old_path):
#                         os.remove(old_path)
                
#                 ext = file.filename.rsplit('.', 1)[1].lower()
#                 filename = f"{uuid.uuid4().hex}.{ext}"
#                 os.makedirs(UPLOAD_FOLDER, exist_ok=True)
#                 filepath = os.path.join(UPLOAD_FOLDER, filename)
#                 file.save(filepath)
#                 tip.image_url = f"/static/uploads/tips/{filename}"
#         else:
#             data = request.get_json()
#             if not data:
#                 return jsonify({'success': False, 'message': 'No update data provided'}), 400

#             if 'title' in data: tip.title = data['title'].strip()
#             if 'content' in data: tip.content = data['content'].strip()
#             if 'category' in data: tip.category = data['category']
#             if 'image_url' in data: tip.image_url = data['image_url']

#         db.session.commit()
#         return jsonify({'success': True, 'message': 'Tip updated successfully', 'data': tip.to_dict()}), 200
        
#     except SQLAlchemyError as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Database error', 'error': str(e)}), 500
#     except Exception as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Unexpected error', 'error': str(e)}), 500

# @tips_bp.route('/<int:tip_id>', methods=['DELETE'])
# @jwt_required()
# def delete_tip(tip_id):
#     try:
#         tip = db.session.get(Tip, tip_id)
#         if not tip:
#             return jsonify({'success': False, 'message': 'Tip not found'}), 404

#         if tip.image_url:
#             old_filename = tip.image_url.split('/')[-1]
#             image_path = os.path.join(UPLOAD_FOLDER, old_filename)
#             if os.path.exists(image_path):
#                 os.remove(image_path)

#         db.session.delete(tip)
#         db.session.commit()
#         return jsonify({'success': True, 'message': 'Tip deleted successfully'}), 200
#     except SQLAlchemyError as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Database error', 'error': str(e)}), 500
#     except Exception as e:
#         db.session.rollback()
#         return jsonify({'success': False, 'message': 'Unexpected error', 'error': str(e)}), 500

import os
import uuid
from flask import Blueprint, request, jsonify, send_from_directory
from sqlalchemy import select
from sqlalchemy.exc import SQLAlchemyError
from flask_jwt_extended import jwt_required
from flask_cors import cross_origin
from werkzeug.utils import secure_filename
from app.extensions import db
from app.models.tips import Tip

tips_bp = Blueprint('tips', __name__)

ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg', 'gif', 'webp'}
UPLOAD_FOLDER = 'static/uploads/tips'

def allowed_file(filename):
    """Check if file extension is allowed"""
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


# ─────────────────────────────────────────────────────────────
# 📋 GET ALL TIPS - FIXED PATH + CORS
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips', methods=['GET', 'OPTIONS'])
@tips_bp.route('/tips/', methods=['GET', 'OPTIONS'])
@cross_origin()
def get_all_tips():
    """Fetch all tips, optionally filtered by category"""
    try:
        category = request.args.get('category')
        stmt = select(Tip)
        
        if category and category.lower() != 'all':
            stmt = stmt.where(Tip.category == category)
            
        stmt = stmt.order_by(Tip.created_at.desc())
        tips = db.session.scalars(stmt).all()
        
        return jsonify({
            'success': True, 
            'data': [tip.to_dict() for tip in tips],
            'count': len(tips)
        }), 200
        
    except SQLAlchemyError as e:
        return jsonify({
            'success': False, 
            'message': 'Database error while fetching tips', 
            'error': str(e)
        }), 500
    except Exception as e:
        return jsonify({
            'success': False, 
            'message': 'Failed to fetch tips', 
            'error': str(e)
        }), 500


# ─────────────────────────────────────────────────────────────
# 🔍 GET SINGLE TIP - FIXED PATH + CORS
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips/<int:tip_id>', methods=['GET', 'OPTIONS'])
@cross_origin()
def get_tip(tip_id):
    """Fetch a single tip by ID"""
    try:
        tip = db.session.get(Tip, tip_id)
        if not tip:
            return jsonify({'success': False, 'message': 'Tip not found'}), 404
        return jsonify({'success': True, 'data': tip.to_dict()}), 200
    except SQLAlchemyError as e:
        return jsonify({
            'success': False, 
            'message': 'Database error', 
            'error': str(e)
        }), 500
    except Exception as e:
        return jsonify({
            'success': False, 
            'message': 'Failed to fetch tip', 
            'error': str(e)
        }), 500


# ─────────────────────────────────────────────────────────────
# 🖼️ SERVE TIP IMAGES VIA API (CORS-Safe Alternative)
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips/images/<filename>', methods=['GET', 'OPTIONS'])
@cross_origin()
def serve_tip_image_api(filename):
    """Serve tip images via API path to ensure CORS headers are included"""
    try:
        return send_from_directory(UPLOAD_FOLDER, filename)
    except FileNotFoundError:
        return jsonify({'success': False, 'message': 'Image not found'}), 404
    except Exception as e:
        return jsonify({'success': False, 'message': 'Failed to serve image', 'error': str(e)}), 500


# ─────────────────────────────────────────────────────────────
# ➕ CREATE TIP - FIXED PATH + CORS + FILE HANDLING
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips', methods=['POST', 'OPTIONS'])
@cross_origin()
@jwt_required()
def create_tip():
    """Create a new tip (supports JSON or multipart/form-data)"""
    try:
        # Handle multipart form (with image upload)
        if request.files:
            title = request.form.get('title', '').strip()
            content = request.form.get('content', '').strip()
            category = request.form.get('category', 'General')
            file = request.files.get('image')
            
            if not title or not content:
                return jsonify({'success': False, 'message': 'Title and content are required'}), 400
            
            image_url = None
            if file and file.filename and allowed_file(file.filename):
                ext = file.filename.rsplit('.', 1)[1].lower()
                filename = f"{uuid.uuid4().hex}.{ext}"
                os.makedirs(UPLOAD_FOLDER, exist_ok=True)
                filepath = os.path.join(UPLOAD_FOLDER, filename)
                file.save(filepath)
                # ✅ Store path that works with both direct and API serving
                image_url = f"/static/uploads/tips/{filename}"
            
            tip = Tip(
                title=title, 
                content=content, 
                category=category, 
                image_url=image_url
            )
        else:
            # Handle JSON request
            data = request.get_json()
            if not data:
                return jsonify({'success': False, 'message': 'Request body must be JSON'}), 400
                
            title = data.get('title', '').strip()
            content = data.get('content', '').strip()
            
            if not title or not content:
                return jsonify({'success': False, 'message': 'Title and content are required'}), 400

            tip = Tip(
                title=title,
                content=content,
                category=data.get('category', 'General'),
                image_url=data.get('image_url')
            )
        
        db.session.add(tip)
        db.session.commit()
        
        return jsonify({
            'success': True, 
            'message': 'Tip created successfully', 
            'data': tip.to_dict()
        }), 201
        
    except SQLAlchemyError as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Database error', 
            'error': str(e)
        }), 500
    except Exception as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Unexpected error', 
            'error': str(e)
        }), 500


# ─────────────────────────────────────────────────────────────
# ✏️ UPDATE TIP - FIXED PATH + CORS + FILE HANDLING
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips/<int:tip_id>', methods=['PUT', 'PATCH', 'OPTIONS'])
@cross_origin()
@jwt_required()
def update_tip(tip_id):
    """Update an existing tip (supports JSON or multipart/form-data)"""
    try:
        tip = db.session.get(Tip, tip_id)
        if not tip:
            return jsonify({'success': False, 'message': 'Tip not found'}), 404

        # Handle multipart form (with image upload)
        if request.files:
            file = request.files.get('image')
            title = request.form.get('title')
            content = request.form.get('content')
            category = request.form.get('category')
            
            if title is not None: 
                tip.title = title.strip()
            if content is not None: 
                tip.content = content.strip()
            if category is not None: 
                tip.category = category
            
            # Handle new image upload
            if file and file.filename and allowed_file(file.filename):
                # Remove old image if exists
                if tip.image_url:
                    old_filename = tip.image_url.split('/')[-1]
                    old_path = os.path.join(UPLOAD_FOLDER, old_filename)
                    if os.path.exists(old_path):
                        os.remove(old_path)
                
                # Save new image
                ext = file.filename.rsplit('.', 1)[1].lower()
                filename = f"{uuid.uuid4().hex}.{ext}"
                os.makedirs(UPLOAD_FOLDER, exist_ok=True)
                filepath = os.path.join(UPLOAD_FOLDER, filename)
                file.save(filepath)
                tip.image_url = f"/static/uploads/tips/{filename}"
        else:
            # Handle JSON request
            data = request.get_json()
            if not data:
                return jsonify({'success': False, 'message': 'No update data provided'}), 400

            if 'title' in data and data['title'] is not None: 
                tip.title = data['title'].strip()
            if 'content' in data and data['content'] is not None: 
                tip.content = data['content'].strip()
            if 'category' in data and data['category'] is not None: 
                tip.category = data['category']
            if 'image_url' in data: 
                tip.image_url = data['image_url']

        db.session.commit()
        return jsonify({
            'success': True, 
            'message': 'Tip updated successfully', 
            'data': tip.to_dict()
        }), 200
        
    except SQLAlchemyError as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Database error', 
            'error': str(e)
        }), 500
    except Exception as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Unexpected error', 
            'error': str(e)
        }), 500


# ─────────────────────────────────────────────────────────────
# 🗑️ DELETE TIP - FIXED PATH + CORS
# ─────────────────────────────────────────────────────────────
@tips_bp.route('/tips/<int:tip_id>', methods=['DELETE', 'OPTIONS'])
@cross_origin()
@jwt_required()
def delete_tip(tip_id):
    """Delete a tip and optionally its associated image"""
    try:
        tip = db.session.get(Tip, tip_id)
        if not tip:
            return jsonify({'success': False, 'message': 'Tip not found'}), 404

        # Delete associated image file if exists
        if tip.image_url:
            old_filename = tip.image_url.split('/')[-1]
            image_path = os.path.join(UPLOAD_FOLDER, old_filename)
            if os.path.exists(image_path):
                os.remove(image_path)

        db.session.delete(tip)
        db.session.commit()
        return jsonify({'success': True, 'message': 'Tip deleted successfully'}), 200
        
    except SQLAlchemyError as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Database error', 
            'error': str(e)
        }), 500
    except Exception as e:
        db.session.rollback()
        return jsonify({
            'success': False, 
            'message': 'Unexpected error', 
            'error': str(e)
        }), 500