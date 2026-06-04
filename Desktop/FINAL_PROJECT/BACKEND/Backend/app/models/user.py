# from app.extensions import db
# from werkzeug.security import generate_password_hash, check_password_hash

# class User(db.Model):
#     __tablename__ = "user"
#     id = db.Column(db.Integer, primary_key=True)

#     name = db.Column(db.String(100), nullable=False)
#     age = db.Column(db.Integer, nullable=False)
#     email = db.Column(db.String(120), unique=True, nullable=False)
#     usertype = db.Column(db.String(50), default="farmer")
#     profile_image = db.Column(db.String(500), nullable=True)
    
#     soil_scan_credits = db.Column(db.Integer, default=0) 
#     password = db.Column(db.String(255), nullable=False)

#     def set_password(self, password):
#         self.password = generate_password_hash(password)

#     def check_password(self, password):
#         return check_password_hash(self.password, password)

from app.extensions import db
from werkzeug.security import generate_password_hash, check_password_hash


class User(db.Model):
    __tablename__ = "user"
    id = db.Column(db.Integer, primary_key=True)

    name = db.Column(db.String(100), nullable=False)
    age = db.Column(db.Integer, nullable=True)
    email = db.Column(db.String(120), unique=True, nullable=False)
    usertype = db.Column(db.String(50), default="farmer")
    profile_image = db.Column(db.String(500), nullable=True)

    soil_scan_credits = db.Column(db.Integer, default=0)
    password = db.Column(db.String(255), nullable=False)

    def set_password(self, password):
        self.password = generate_password_hash(password)

    def check_password(self, password):
        return check_password_hash(self.password, password)

    @property
    def is_admin(self):
        """Returns True if this user has admin or superadmin privileges."""
        return self.usertype.lower() in ('admin', 'superadmin')

    def to_dict(self):
        """Serialize user to dict — used in all API responses."""
        return {
            "id": self.id,
            "name": self.name,
            "age": self.age,
            "email": self.email,
            "usertype": self.usertype,
            # 'role' mirrors usertype in lowercase so Flutter isAdmin() works
            "role": self.usertype.lower(),
            "profile_image": self.profile_image,
            "soil_scan_credits": self.soil_scan_credits,
            "is_admin": self.is_admin,
        }