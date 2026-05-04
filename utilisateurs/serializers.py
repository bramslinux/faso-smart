from rest_framework import serializers
from django.core.mail import send_mail
from django.conf import settings
import uuid
from .models import (
    Eleve, Utilisateur, ChefEtablissement, Caissier, Censeur,
    Enseignant, Parent, ProfilEnseignant,Fonctionnalite
)
from django.contrib.auth.hashers import make_password
from rest_framework_simplejwt.tokens import RefreshToken
from django.utils import timezone
from administration.models import SouscriptionEtablissement

# ----------------- Utilisateur -----------------
class UtilisateurSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, required=True)

    class Meta:
        model = Utilisateur
        fields = ['id', 'email', 'nom', 'prenom', 'role', 'password']

    def validate_role(self, value):
        request = self.context.get('request')
        user = request.user if request else None
        if value == 'chef' and (not user or not user.is_superuser):
            raise serializers.ValidationError(
                "Seul l'administrateur peut créer un chef d'établissement."
            )
        if value in ['censeur', 'caissier', 'enseignant'] and (not user or user.role != 'chef'):
            raise serializers.ValidationError(
                "Seul un chef d'établissement peut créer un censeur, caissier ou enseignant."
            )
        return value

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def create(self, validated_data):
        password = validated_data.pop('password')
        role = validated_data.get('role')
        if role == 'chef':
            user = ChefEtablissement(**validated_data)
        elif role == 'censeur':
            user = Censeur(**validated_data)
        elif role == 'caissier':
            user = Caissier(**validated_data)
        elif role == 'enseignant':
            user = Enseignant(**validated_data)
        else:
            user = Utilisateur(**validated_data)
        user.set_password(password)
        user.save()
        return user

# ----------------- Eleve -----------------
class EleveSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, required=True)
    photo = serializers.ImageField(required=False, allow_null=True)
    date_inscription = serializers.DateField(default=timezone.now().date)
    diplome = serializers.FileField(required=False, allow_null=True)

    class Meta:
        model = Eleve
        fields = [
            "id", "nom", "prenom", "email", "telephone",
            "password", "date_naissance", "genre", "date_inscription", "photo","diplome"
        ]

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def create(self, validated_data):
        password = validated_data.pop('password')
        validated_data["role"] = "eleve"
        user = Eleve(**validated_data)
        user.set_password(password)
        user.save()
        return user

# ----------------- Parent -----------------
class ParentSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, required=True)

    class Meta:
        model = Parent
        fields = [
            "id", "nom", "prenom", "email", "telephone", "role",
            "password", "date_creation", "statut", "date_naissance",
            "genre", "lien_parent"
        ]

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def validate_role(self, value):
        if value != 'parent':
            raise serializers.ValidationError("Le rôle doit être 'parent'.")
        return value

    def create(self, validated_data):
        password = validated_data.pop('password')
        validated_data['role'] = 'parent'
        user = Parent(**validated_data)
        user.set_password(password)
        user.save()
        return user

# ----------------- Chef, Caissier, Censeur -----------------
class ChefEtablissementSerializer(serializers.ModelSerializer):
    #password = serializers.CharField(write_only=True, required=True)
    date_embauche = serializers.DateField(default=timezone.now().date)

    class Meta:
        model = ChefEtablissement
        fields = '__all__'
        read_only_fields = ['password']
        

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def create(self, validated_data):
        password= f"PWD-{uuid.uuid4().hex[:7].upper()}"
        validated_data['role'] = 'chef'
        validated_data['is_active'] = True
        user = ChefEtablissement(**validated_data)
        user.set_password(password)
        user.save()

        email_dest = getattr(user, 'email', None)
        if email_dest:
            send_mail(
                subject='Création de votre compte Chef ',
                message=(
                    f"Bonjour {user.nom},\n\n"
                    f"Votre compte chef a été créé avec succès.\n"
                    f"Voici vos identifiants :\n"
                    f"Email : {user.email}\n"
                    f"Mot de passe : {password}\n\n"
                    f"Code établissement : {user.etablissement.code_etablissement}\n\n"
                    f"Pensez à le modifier dès votre première connexion."
                ),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[email_dest],
                fail_silently=False,
            )
        user.generated_password = password
        return user

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        # Inclure le mot de passe généré dans la réponse si disponible
        if hasattr(instance, 'generated_password'):
            representation['generated_password'] = instance.generated_password
            representation['code_etablissement'] = instance.etablissement.code_etablissement if instance.etablissement else None
        return representation

class CaissierSerializer(serializers.ModelSerializer):
    date_embauche = serializers.DateField(default=timezone.now().date)
    generated_password = serializers.CharField(read_only=True, required=False)
    code_etablissement = serializers.CharField(read_only=True, required=False)

    class Meta:
        model = Caissier
        fields = '__all__'
        read_only_fields = ['password']  
        extra_kwargs = {
            'etablissement': {'required': False}
        }

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")
    
    def create(self, validated_data):
        # Génération du mot de passe
        password = f"PWD-{uuid.uuid4().hex[:7].upper()}"
        validated_data['role'] = 'caissier'
        validated_data['is_active'] = True

        # Récupération de l'établissement depuis le contexte si fourni
        etablissement = self.context.get('etablissement')
        if etablissement:
            validated_data['etablissement'] = etablissement

        # Création du caissier
        user = Caissier(**validated_data)
        user.set_password(password)
        user.save()

        # Envoi d'email automatique
        email_dest = getattr(user, 'email', None)
        if email_dest:
            # Récupérer le code établissement pour l'email
            code_etab = user.etablissement.code_etablissement if user.etablissement else 'N/A'
            
            send_mail(
                subject='Création de votre compte Caissier',
                message=(
                    f"Bonjour {user.nom},\n\n"
                    f"Votre compte caissier a été créé avec succès.\n"
                    f"Voici vos identifiants :\n"
                    f"Email : {user.email}\n"
                    f"Mot de passe : {password}\n"
                    f"Code établissement : {code_etab}\n\n"
                    f"Pensez à modifier votre mot de passe dès votre première connexion."
                ),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[email_dest],
                fail_silently=False,
            )

        # Stocker le mot de passe généré pour le retourner
        user.generated_password = password
        return user

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        
        # Inclure le mot de passe généré dans la réponse si disponible
        if hasattr(instance, 'generated_password'):
            representation['generated_password'] = instance.generated_password
        
        # Toujours inclure le code établissement
        if instance.etablissement:
            representation['code_etablissement'] = instance.etablissement.code_etablissement
        else:
            representation['code_etablissement'] = None
        
        # Debug: afficher ce qui est retourné
        print(f"🔍 [SERIALIZER] Representation: {representation}")
            
        return representation


class CenseurSerializer(serializers.ModelSerializer):
    date_embauche = serializers.DateField(default=timezone.now().date)
    generated_password = serializers.CharField(read_only=True, required=False)
    code_etablissement = serializers.CharField(read_only=True, required=False)

    class Meta:
        model = Censeur
        fields = '__all__'
        read_only_fields = ['password']
        extra_kwargs = {
            'etablissement': {'required': False}
        }

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")
    
    def create(self, validated_data):
        # Génération du mot de passe
        password = f"PWD-{uuid.uuid4().hex[:7].upper()}"
        validated_data['role'] = 'censeur'
        validated_data['is_active'] = True

        # Récupération de l'établissement depuis le contexte
        etablissement = self.context.get('etablissement')
        if etablissement:
            validated_data['etablissement'] = etablissement

        # Création du censeur
        user = Censeur(**validated_data)
        user.set_password(password)
        user.save()

        # Envoi d'email automatique
        email_dest = getattr(user, 'email', None)
        if email_dest:
            # Récupérer le code établissement pour l'email
            code_etab = user.etablissement.code_etablissement if user.etablissement else 'N/A'
            
            send_mail(
                subject='Création de votre compte Censeur',
                message=(
                    f"Bonjour {user.nom},\n\n"
                    f"Votre compte censeur a été créé avec succès.\n"
                    f"Voici vos identifiants :\n"
                    f"Email : {user.email}\n"
                    f"Mot de passe : {password}\n"
                    f"Code établissement : {code_etab}\n\n"
                    f"Pensez à modifier votre mot de passe dès votre première connexion."
                ),
                from_email=settings.DEFAULT_FROM_EMAIL,
                recipient_list=[email_dest],
                fail_silently=False,
            )

        # Stocker le mot de passe généré pour le retourner
        user.generated_password = password
        return user

    def to_representation(self, instance):
        representation = super().to_representation(instance)
        
        # Inclure le mot de passe généré dans la réponse si disponible
        if hasattr(instance, 'generated_password'):
            representation['generated_password'] = instance.generated_password
        
        # Toujours inclure le code établissement
        if instance.etablissement:
            representation['code_etablissement'] = instance.etablissement.code_etablissement
        else:
            representation['code_etablissement'] = None
        
        # Debug: afficher ce qui est retourné
        print(f"🔍 [SERIALIZER] Representation: {representation}")
            
        return representation
# ----------------- Enseignant -----------------
class EnseignantSerializer(serializers.ModelSerializer):
    grade = serializers.FileField(required=False, allow_null=True)

    class Meta:
        model = Enseignant
        fields = '__all__'

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def create(self, validated_data):
        groups = validated_data.pop('groups', [])
        permissions = validated_data.pop('user_permissions', [])
        password = validated_data.pop('password', None)
        fonctionnalites = validated_data.pop('fonctionnalites', []) 
        validated_data['role'] = 'enseignant'
        validated_data['is_active'] = True
        user = Enseignant(**validated_data)
        if password:
            user.set_password(password)
        user.save()
        if groups:
            user.groups.set(groups)
        if permissions:
            user.user_permissions.set(permissions)

        if fonctionnalites:  # <-- on rétablit la relation ici
            user.fonctionnalites.set(fonctionnalites)
        return user

# ----------------- JWT -----------------
class MyTokenObtainPairSerializer(serializers.Serializer):
    email = serializers.EmailField()
    password = serializers.CharField(write_only=True)

    def validate(self, attrs):
        email = attrs.get('email')
        password = attrs.get('password')
        try:
            user = Utilisateur.objects.get(email=email)
        except Utilisateur.DoesNotExist:
            raise serializers.ValidationError("Utilisateur non trouvé")
        if not user.check_password(password):
            raise serializers.ValidationError("Mot de passe incorrect")
        refresh = RefreshToken.for_user(user)
        refresh['role'] = user.role
        refresh['nom'] = user.nom
        refresh['prenom'] = user.prenom
        refresh['email'] = user.email
        return {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
            'user': {
                'id': user.id,
                'email': user.email,
                'nom': user.nom,
                'prenom': user.prenom,
                'role': user.role,
                'lien_parent': getattr(user, 'lien_parent', '') if user.role == 'parent' else ''
            }
        }

# ----------------- Profil Enseignant -----------------
class ProfilEnseignantCreateSerializer(serializers.ModelSerializer):
    email = serializers.EmailField(write_only=True)
    matricule = serializers.CharField(read_only=True)
    
    class Meta:
        model = ProfilEnseignant
        fields = ['email', 'matricule', 'specialite', 'date_embauche']

    def validate_email(self, value):
        try:
            enseignant = Enseignant.objects.get(email=value)
        except Enseignant.DoesNotExist:
            raise serializers.ValidationError("Cet email n'appartient à aucun enseignant.")
        return value

    def create(self, validated_data):
        # Récupérer l'enseignant via l'email
        email = validated_data.pop('email')
        enseignant = Enseignant.objects.get(email=email)

        # Le chef connecté est déjà request.user
        chef = self.context['request'].user

        # Récupérer l'établissement via la souscription
        souscription = SouscriptionEtablissement.objects.filter(chef=chef).first()
        if not souscription:
            raise serializers.ValidationError("Le chef n'a aucun établissement souscrit.")
        etablissement = souscription.etablissement

    
        # Vérifier si le profil existe déjà
        if ProfilEnseignant.objects.filter(enseignant=enseignant, etablissement=etablissement).exists():
            raise serializers.ValidationError("Cet enseignant a déjà un profil dans cet établissement.")
        matricule = f"ENSE-{uuid.uuid4().hex[:7].upper()}"  # ex: ENS-3F2A9B
        # Créer le profil
        profil = ProfilEnseignant.objects.create(
            enseignant=enseignant,
            etablissement=etablissement,
            matricule=matricule,
            **validated_data
        )
        return profil

class ProfilEnseignantListSerializer(serializers.ModelSerializer):
    profil_id = serializers.IntegerField(source='id', read_only=True)
    prenom = serializers.CharField(source='enseignant.prenom', read_only=True)
    nom = serializers.CharField(source='enseignant.nom', read_only=True)
    email = serializers.CharField(source='enseignant.email', read_only=True)

    class Meta:
        model = ProfilEnseignant
        fields = ['profil_id', 'prenom', 'nom','email']



class AdministrateurSerializer(serializers.ModelSerializer):
    password = serializers.CharField(write_only=True, required=True)

    class Meta:
        model = Utilisateur
        fields = [
            "id", "nom", "prenom", "email", "telephone", "role",
            "password", "date_creation", "statut", "date_naissance",
            "genre"
        ]

    def validate_password(self, value):
        if value and not value.startswith('pbkdf2_sha256$'):
            return value
        raise serializers.ValidationError("Mot de passe invalide")

    def validate_role(self, value):
        if value != 'administrateur':
            raise serializers.ValidationError("Le rôle doit être 'administrateur'.")
        return value

    def create(self, validated_data):
        password = validated_data.pop('password')
        validated_data['role'] = 'administrateur'
        user = Utilisateur(**validated_data)
        user.set_password(password)
        user.is_superuser = True
        user.is_staff = True
        user.save()
        return user
    

class  fonctionnaliterSerializer(serializers.ModelSerializer):
       class Meta:
        model = Fonctionnalite
        fields = ['id', 'code', 'description']