from pathlib import Path
from datetime import timedelta
import os

# ================= BASE DIR =================
BASE_DIR = Path(__file__).resolve().parent.parent

# ================= SECRET KEY =================
SECRET_KEY = os.getenv('DJANGO_SECRET_KEY', 'django-insecure-dev-key')

# ================= DEBUG =================
DEBUG = True

# ================= INSTALLED APPS =================
INSTALLED_APPS = [
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',

    'corsheaders',
    'rest_framework',
    "smart_selects",

    'scolarite',
    'administration',
    'utilisateurs',
    'pedagogie',
    'communication',
    'parents',
    
]

# ================= MIDDLEWARE =================
MIDDLEWARE = [
    'django.middleware.security.SecurityMiddleware',
    'corsheaders.middleware.CorsMiddleware',
    'django.contrib.sessions.middleware.SessionMiddleware',
    'django.middleware.common.CommonMiddleware',
    'django.middleware.csrf.CsrfViewMiddleware',
    'django.contrib.auth.middleware.AuthenticationMiddleware',
    'django.contrib.messages.middleware.MessageMiddleware',
    'django.middleware.clickjacking.XFrameOptionsMiddleware',
]

# ================= CORS =================
CORS_ALLOWED_ORIGINS = [
    "http://localhost:8000",
    "http://127.0.0.1",
    #'http://eb13ae0c7c69.ngrok-free.app',
    'https://c105-154-66-167-173.ngrok-free.app'
    #"http://10.0.2.2:8000",
   #"https://ad01bf33d628.ngrok-free.app"
   #"https://05b77fb03206.ngrok-free.app"
   #"https://unavenged-conqueringly-fanny.ngrok-free.dev"
]

ALLOWED_HOSTS = [
    #'eb13ae0c7c69.ngrok-free.app',
    'c105-154-66-167-173.ngrok-free.app',
    '127.0.0.1',
    'localhost',
    #"ad01bf33d628.ngrok-free.app"
    #"05b77fb03206.ngrok-free.app"
    #"unavenged-conqueringly-fanny.ngrok-free.dev"
]
# Si tu veux autoriser toutes les origines pendant le dev
# CORS_ALLOW_ALL_ORIGINS = True

# ================= TEMPLATES =================
TEMPLATES = [{
    'BACKEND': 'django.template.backends.django.DjangoTemplates',
    'DIRS': [BASE_DIR / 'templates'],
    'APP_DIRS': True,
    'OPTIONS': {
        'context_processors': [
            'django.template.context_processors.debug',
            'django.template.context_processors.request',
            'django.contrib.auth.context_processors.auth',
            'django.contrib.messages.context_processors.messages',
        ],
    },
}]

FRONTEND_URL = "http://localhost:8000/api"
# ================= STATIC =================
STATIC_URL = '/static/'
STATICFILES_DIRS = [BASE_DIR / 'static']
STATIC_ROOT = BASE_DIR / 'staticfiles'

# ================= DATABASE =================
DATABASES = {
    'default': {
        'ENGINE': 'django.db.backends.sqlite3',
        'NAME': BASE_DIR / 'db.sqlite3',
    }
}

# ================= AUTH =================
AUTH_USER_MODEL = 'utilisateurs.Utilisateur'

# ================= REST FRAMEWORK =================
REST_FRAMEWORK = {
    'DEFAULT_AUTHENTICATION_CLASSES': [
        'rest_framework_simplejwt.authentication.JWTAuthentication',
    ],
    'DEFAULT_PERMISSION_CLASSES': [
        'rest_framework.permissions.IsAuthenticated',
    ],
}

# ================= SIMPLE JWT =================
SIMPLE_JWT = {
    'ACCESS_TOKEN_LIFETIME': timedelta(days=30),
    'REFRESH_TOKEN_LIFETIME': timedelta(days=30),
    'ROTATE_REFRESH_TOKENS': True,
    'BLACKLIST_AFTER_ROTATION': True,
    'ALGORITHM': 'HS256',
    'SIGNING_KEY': SECRET_KEY,
    'AUTH_HEADER_TYPES': ('Bearer',),
}
"""
# ================= LOGGING =================
LOGGING = {
    'version': 1,
    'disable_existing_loggers': False,
    'handlers': {
        'console': {'class': 'logging.StreamHandler'},
    },
    'loggers': {
        'django': {'handlers': ['console'], 'level': 'DEBUG'},
        'utilisateurs': {'handlers': ['console'], 'level': 'DEBUG'},
    },
}
"""
# ================= URLS =================
ROOT_URLCONF = 'school.urls'
CORS_ALLOW_ALL_ORIGINS = True
CORS_ALLOW_METHODS = ['GET','POST','PUT','PATCH','DELETE','OPTIONS']
CORS_ALLOW_HEADERS = ['content-type','authorization','x-csrftoken','ngrok-skip-browser-warning','user-agent']




# Password validation
# https://docs.djangoproject.com/en/4.2/ref/settings/#auth-password-validators

AUTH_PASSWORD_VALIDATORS = [
    {
        'NAME': 'django.contrib.auth.password_validation.UserAttributeSimilarityValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.MinimumLengthValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.CommonPasswordValidator',
    },
    {
        'NAME': 'django.contrib.auth.password_validation.NumericPasswordValidator',
    },
]

EMAIL_BACKEND = 'django.core.mail.backends.smtp.EmailBackend'
EMAIL_HOST = 'smtp.gmail.com'
EMAIL_PORT = 587
EMAIL_USE_TLS = True
EMAIL_HOST_USER = 'sdgbrams@gmail.com'
EMAIL_HOST_PASSWORD = 'dhnl txgs nngd hfkm'
DEFAULT_FROM_EMAIL = 'sdgbrams@gmail.com'



# Clés PayDunya (mode test ou production)
PAYDUNYA = {
    "MASTER_KEY": "0hN52yYr-8wmF-R8e3-BZq0-sMw6wxApWACv",
    "PRIVATE_KEY": "test_private_LKaC9T8rUtzocCgY95sMqSZHsSQ",
    "PUBLIC_KEY": "test_public_cBZIrmutehy68hnHXGweXy8VohW",
    "TOKEN": "JVBQCqgmV4LFTll9QF15",
    "MODE": "test"  # "live" pour le mode production
}

PAYDUNYA["IPN_URL"] = "https://c105-154-66-167-173.ngrok-free.app/api/administration/souscriptions/ipn"

CSRF_TRUSTED_ORIGINS = [
    "https://c105-154-66-167-173.ngrok-free.app",
]