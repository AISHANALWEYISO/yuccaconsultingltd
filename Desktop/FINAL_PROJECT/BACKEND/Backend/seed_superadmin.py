# seed_superadmin.py
import os
import sys

# Add your project root to Python path
sys.path.insert(0, os.path.abspath(os.path.dirname(__file__)))

from app import create_app, db
from app.models.user import User

def create_superadmin():
    app = create_app()
    
    with app.app_context():
        admin_email = "superadmin@yuccaconsult.com"
        
        # Check if already exists
        if User.query.filter_by(email=admin_email).first():
            print("⚠️ SuperAdmin already exists. Skipping creation.")
            return

        # Create SuperAdmin
        superadmin = User(
            name="Yucca Super Admin",
            email=admin_email,
            usertype="SuperAdmin",
            age=None
        )
        superadmin.set_password("SecureSuperAdmin2024!")  
        
        db.session.add(superadmin)
        db.session.commit()
        
        print(" SuperAdmin created successfully!")
        print(f" Email: {admin_email}")
        print(f"Password: SecureSuperAdmin2024!")

if __name__ == "__main__":
    create_superadmin()