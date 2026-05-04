from rest_framework import viewsets, status, serializers
from rest_framework.permissions import IsAuthenticated, AllowAny
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework.parsers import MultiPartParser, FormParser, JSONParser
from rest_framework.decorators import api_view, permission_classes
from rest_framework.decorators import action
from django.db.models.signals import post_save
from django.dispatch import receiver
from django.core.mail import send_mail

from .models import Utilisateur, Fonctionnalite
from django.shortcuts import get_object_or_404
import logging
# Import des modèles
from .models import (
    Eleve, Utilisateur, ChefEtablissement, ProfilEnseignant,
    Caissier, Censeur, Enseignant, Parent
)
from administration.models import SouscriptionEtablissement,Periode,Salle
from scolarite.models import Cours
# Import des serializers
from .serializers import (
    EleveSerializer, UtilisateurSerializer, ProfilEnseignantCreateSerializer,ProfilEnseignantListSerializer,
    ChefEtablissementSerializer, CaissierSerializer, CenseurSerializer,
    EnseignantSerializer, ParentSerializer, MyTokenObtainPairSerializer, AdministrateurSerializer,fonctionnaliterSerializer
)

# ----------------- ViewSets -----------------
#class UtilisateurViewSet(viewsets.ModelViewSet):
 #   queryset = Utilisateur.objects.all()
 #   serializer_class = UtilisateurSerializer
  #  permission_classes = [IsAuthenticated]

# ----------------- ViewSets -----------------
class AdministrateurViewSet(viewsets.ModelViewSet):
    queryset = Utilisateur.objects.all()
    serializer_class = AdministrateurSerializer
    permission_classes = [IsAuthenticated]

    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)

class EleveViewSet(viewsets.ModelViewSet):
    queryset = Eleve.objects.all()
    serializer_class = EleveSerializer
    permission_classes = [AllowAny]
    parser_classes = [MultiPartParser, FormParser, JSONParser]

    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)


class ChefEtablissementViewSet(viewsets.ModelViewSet):
    queryset = ChefEtablissement.objects.all()
    serializer_class = ChefEtablissementSerializer
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)


class CaissierViewSet(viewsets.ModelViewSet):
    queryset = Caissier.objects.all()
    serializer_class = CaissierSerializer
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_queryset(self):
        user = self.request.user
        logger.info(f"Utilisateur connecté : {user} ({type(user)})")

        if hasattr(user, 'chefetablissement'):
            logger.info(f"Utilisateur est un censeur. Etablissement: {user.chefetablissement.etablissement}")
            for caissier in Caissier.objects.all():
                logger.info(f":{caissier.id}: {caissier.etablissement}")
            return Caissier.objects.filter(etablissement=user.chefetablissement.etablissement)
        return Caissier.objects.all()
    
    def create(self, request, *args, **kwargs):
        user = request.user

        # Vérification du rôle
        if not hasattr(user, "chefetablissement"):
            return Response(
                {"error": "Seul le chef d’établissement peut créer un caissier."},
                status=status.HTTP_403_FORBIDDEN
            )

        # Récupération automatique de l’établissement du chef
        etablissement = user.chefetablissement.etablissement
        logger.info(f"Création d’un caissier pour l’établissement : {etablissement}")

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        # Création du caissier avec l’établissement du chef
        caissier = serializer.save(etablissement=etablissement)

        return Response(
            {"message": "✅ Caissier créé avec succès", "caissier": CaissierSerializer(caissier).data},
            status=status.HTTP_201_CREATED
        )

    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)



class CenseurViewSet(viewsets.ModelViewSet):
    queryset = Censeur.objects.all()
    serializer_class = CenseurSerializer
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_queryset(self):
        user = self.request.user
        logger.info(f"Utilisateur connecté : {user} ({type(user)})")

        if hasattr(user, 'chefetablissement'):
            for censeur in Censeur.objects.all():
                logger.info(f":{censeur.id}: {censeur.etablissement}")
            return Censeur.objects.filter(etablissement=user.chefetablissement.etablissement)
        return Censeur.objects.all()

    def create(self, request, *args, **kwargs):
        user = request.user

        # Seul le chef d'établissement peut créer un censeur
        if not hasattr(user, "chefetablissement"):
            return Response(
                {"error": "Seul le chef d’établissement peut créer un censeur."},
                status=status.HTTP_403_FORBIDDEN
            )

        # ✅ Définition de l'établissement ici
        etablissement = user.chefetablissement.etablissement

        # Vérifier si un censeur existe déjà pour cet établissement
        if Censeur.objects.filter(etablissement=etablissement).exists():
            return Response(
                {"error": "Cet établissement a déjà un censeur."},
                status=status.HTTP_400_BAD_REQUEST
            )

        serializer = self.get_serializer(data=request.data, context={'etablissement': etablissement})
        serializer.is_valid(raise_exception=True)
        censeur = serializer.save(etablissement=etablissement)

        return Response(
            {
                "message": "✅ Censeur créé avec succès",
                "censeur": CenseurSerializer(censeur).data
            },
            status=status.HTTP_201_CREATED
        )
    
    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)



class EnseignantViewSet(viewsets.ModelViewSet):
    queryset = Enseignant.objects.all()
    serializer_class = EnseignantSerializer
    permission_classes = [AllowAny]
    authentication_classes = []  

    def update(self, request, *args, **kwargs):
        """
        Permet de mettre à jour le profil (nom, email, etc.)
        et changer le mot de passe si current_password + new_password sont fournis.
        """
        partial = kwargs.pop('partial', True)
        instance = self.get_object()
        data = request.data.copy()

        # Changement de mot de passe
        current_password = data.get('current_password')
        new_password = data.get('new_password')

        if current_password and new_password:
            if not instance.check_password(current_password):
                return Response({'detail': 'Mot de passe actuel incorrect'}, status=status.HTTP_400_BAD_REQUEST)
            if len(new_password) < 8:
                return Response({'detail': 'Le nouveau mot de passe doit contenir au moins 8 caractères'}, status=status.HTTP_400_BAD_REQUEST)
            
            # 🔑 Changer le mot de passe correctement
            instance.set_password(new_password)
            instance.save()

            # Supprimer ces champs pour le serializer
            data.pop('current_password')
            data.pop('new_password')

        # Mettre à jour le reste du profil
        serializer = self.get_serializer(instance, data=data, partial=partial)
        serializer.is_valid(raise_exception=True)
        self.perform_update(serializer)

        return Response(serializer.data)


class FonctionnaliterViewSet(viewsets.ModelViewSet):
    queryset = Fonctionnalite.objects.all()
    serializer_class = fonctionnaliterSerializer
    permission_classes = [AllowAny]
    authentication_classes = [JWTAuthentication]  

class ParentViewSet(viewsets.ModelViewSet):
    queryset = Parent.objects.all()
    serializer_class = ParentSerializer
    permission_classes = [AllowAny]
    authentication_classes = [JWTAuthentication]


# ----------------- JWT Auth -----------------
class LoginJWTView(APIView):
    permission_classes = [AllowAny]
    authentication_classes = []

    def post(self, request):
        serializer = MyTokenObtainPairSerializer(data=request.data)
        if serializer.is_valid():
            return Response(serializer.validated_data, status=status.HTTP_200_OK)
        return Response(
            {'detail': serializer.errors.get('non_field_errors', ['Identifiants incorrects'])[0]},
            status=status.HTTP_400_BAD_REQUEST
        )


class ProfileView(APIView):
    authentication_classes = [JWTAuthentication]
    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user
        return Response({
            "email": user.email,
            "nom": user.nom,
            "prenom": user.prenom,
            "role": user.role
        })

logger = logging.getLogger(__name__)

class ProfilEnseignantViewSet(viewsets.ModelViewSet):
    queryset = ProfilEnseignant.objects.all()
    serializer_class = ProfilEnseignantListSerializer  # ✅
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_queryset(self):
        user = self.request.user
        logger.info(f"Utilisateur connecté : {user} ({type(user)})")

        if hasattr(user, 'censeur'):
            logger.info(f"Utilisateur est un censeur. Etablissement: {user.censeur.etablissement}")
            for profil in ProfilEnseignant.objects.all():
                logger.info(f":{profil.id}: {profil.etablissement}")
            return ProfilEnseignant.objects.filter(etablissement=user.censeur.etablissement)
        
        if hasattr(user, 'chefetablissement'):
            logger.info(f"Utilisateur est un censeur. Etablissement: {user.chefetablissement.etablissement}")
            for profil in ProfilEnseignant.objects.all():
                logger.info(f":{profil.id}: {profil.etablissement}")
            return ProfilEnseignant.objects.filter(etablissement=user.chefetablissement.etablissement)
        
        if hasattr(user, 'enseignant'):
            return ProfilEnseignant.objects.filter(enseignant=user.enseignant)
      


        logger.info("Utilisateur sans rôle spécifique : aucun profil retourné")
        return ProfilEnseignant.objects.none()

    def get_serializer_class(self):
        if hasattr(self, 'action') and self.action in ['create']:
            return ProfilEnseignantCreateSerializer
        return ProfilEnseignantListSerializer

    def list(self, request, *args, **kwargs):
        logger.info("--- Début list ---")
        queryset = self.get_queryset()
        logger.info(f"Queryset retourné par get_queryset : {queryset}")
        
        serializer = self.get_serializer(queryset, many=True)
        logger.info(f"Nombre d'éléments sérialisés : {len(serializer.data)}")
        logger.info(f"Contenu de serializer.data : {serializer.data}")
        return Response({'enseignants': serializer.data})
    
    @action(detail=False, methods=['get'])
    def mes_etablissements(self, request):
        """
        Retourne les établissements associés à l'enseignant connecté
        """
        user = request.user
        if not hasattr(user, 'enseignant'):
            return Response({"error": "Utilisateur non enseignant"}, status=400)

        profils = ProfilEnseignant.objects.filter(enseignant=user.enseignant)
        etablissements = [{"id": p.etablissement.id, "nom": p.etablissement.nom} for p in profils]
        return Response(etablissements)

    def create(self, request, *args, **kwargs):
        """"
        Création d’un profil enseignant.
        L’établissement est déterminé selon le type d’utilisateur.
        """
        user = request.user

        # Déterminer l’établissement du créateur
        etablissement = None
        if hasattr(user, "chefetablissement"):
            etablissement = user.chefetablissement.etablissement


        if not etablissement:
            return Response(
                {"error": f"Aucun établissement associé à cet utilisateur ({type(user).__name__})"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        serializer = self.get_serializer(data=request.data, context={'request': request})
        serializer.is_valid(raise_exception=True)

        # Récupérer l’enseignant via l’email
        email = serializer.validated_data['email']
        enseignant = Enseignant.objects.get(email=email)

        # Vérifier si le profil existe déjà
        if ProfilEnseignant.objects.filter(enseignant=enseignant, etablissement=etablissement).exists():
            return Response(
                {"error": "Cet enseignant a déjà un profil dans cet établissement."},
                status=status.HTTP_400_BAD_REQUEST
            )
        profil = serializer.save() 
        # Créer le profil
        #profil = ProfilEnseignant.objects.create(
         #   enseignant=enseignant,
          #  etablissement=etablissement,
           # matricule=profil.matricule,
            #specialite=serializer.validated_data.get('specialite', ''),
            #date_embauche=serializer.validated_data['date_embauche'],
        #)

        output_data = ProfilEnseignantListSerializer(profil).data

        return Response({
            "message": "✅ Profil enseignant créé avec succès !",
            "enseignant": output_data
        }, status=status.HTTP_201_CREATED)
    


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def me(request):
    user = request.user
    etablissement_data = None

    # Récupérer l'établissement selon le rôle
    if hasattr(user, 'chefetablissement'):
        etablissement = user.chefetablissement.etablissement
        etablissement_data = {"id": etablissement.id, "nom": etablissement.nom}
    elif hasattr(user, 'censeur'):
        etablissement = user.censeur.etablissement
        etablissement_data = {"id": etablissement.id, "nom": etablissement.nom}
    elif hasattr(user, 'caissier'):
        etablissement = user.caissier.etablissement
        etablissement_data = {"id": etablissement.id, "nom": etablissement.nom}
    # Pour les enseignants ou autres, si nécessaire
    # elif hasattr(user, 'enseignant')...

    return Response({
        "id": user.id,
        "nom": user.nom,
        "prenom": user.prenom,
        "email": user.email,
        "role": user.role,
        "etablissement": etablissement_data
    })

@api_view(['GET'])
@permission_classes([IsAuthenticated])
def lister_utilisateurs(request):
    """
    Retourne la liste des utilisateurs et leurs fonctionnalités.
    Seulement accessible au rôle 'chef'.
    """
    if request.user.role != 'chef':
        return Response({"detail": "Accès refusé"}, status=403)
    
    data = []
    for u in Utilisateur.objects.exclude(id=request.user.id):
        data.append({
            "id": u.id,
            "nom": u.nom,
            "prenom": u.prenom,
            "role": u.role,
            "fonctionnalites": list(u.fonctionnalites.values_list('code', flat=True))
        })
    return Response(data)

@api_view(['POST'])
@permission_classes([IsAuthenticated])
def modifier_fonctionnalite_utilisateur(request):
    """
    Ajouter ou retirer une fonctionnalité à un utilisateur.
    body JSON attendu: {"user_id": 2, "code_fonctionnalite": "VOIR_STATISTIQUES", "action": "ajouter"}
    """
    if request.user.role != 'chef':
        return Response({"detail": "Accès refusé"}, status=403)
    
    user_id = request.data.get("user_id")
    code_fonctionnalite = request.data.get("code_fonctionnalite")
    action = request.data.get("action")  # "ajouter" ou "retirer"

    utilisateur = get_object_or_404(Utilisateur, id=user_id)
    fonctionnalite = get_object_or_404(Fonctionnalite, code=code_fonctionnalite)

    if action == "ajouter":
        utilisateur.fonctionnalites.add(fonctionnalite)
    elif action == "retirer":
        utilisateur.fonctionnalites.remove(fonctionnalite)
    else:
        return Response({"detail": "Action invalide"}, status=400)

    return Response({
        "id": utilisateur.id,
        "fonctionnalites": list(utilisateur.fonctionnalites.values_list('code', flat=True))
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated])
def modifier_fonctionnalite_utilisateur(request):
    """
    Ajouter ou retirer une fonctionnalité à un utilisateur.
    body JSON attendu: 
    {
        "user_id": 2, 
        "code_fonctionnalite": "VOIR_STATISTIQUES", 
        "action": "ajouter"
    }
    """
    if request.user.role != 'chef':
        return Response({"detail": "Accès refusé"}, status=403)
    
    user_id = request.data.get("user_id")
    code_fonctionnalite = request.data.get("code_fonctionnalite")
    action = request.data.get("action")  # "ajouter" ou "retirer"

    if not user_id or not code_fonctionnalite or not action:
        return Response({"detail": "Paramètres manquants"}, status=400)

    utilisateur = get_object_or_404(Utilisateur, id=user_id)
    fonctionnalite = get_object_or_404(Fonctionnalite, code=code_fonctionnalite)

    if action == "ajouter":
        utilisateur.fonctionnalites.add(fonctionnalite)
    elif action == "retirer":
        utilisateur.fonctionnalites.remove(fonctionnalite)
    else:
        return Response({"detail": "Action invalide"}, status=400)

    return Response({
        "id": utilisateur.id,
        "fonctionnalites": list(utilisateur.fonctionnalites.values_list('code', flat=True))
    })



@api_view(['GET'])
def stats_overview(request):
        """
        Retourne les statistiques globales des utilisateurs par rôle
        """
        # Compte total d'utilisateurs
        total_users = Utilisateur.objects.count()

        # Compte par rôle
        total_parent = Utilisateur.objects.filter(role='parent').count()
        total_eleves = Utilisateur.objects.filter(role='eleve').count()
        total_enseignants = Utilisateur.objects.filter(role='enseignant').count()
        total_chef = Utilisateur.objects.filter(role='chef').count()
        total_censeur = Utilisateur.objects.filter(role='censeur').count()
        total_caissier = Utilisateur.objects.filter(role='caissier').count()
        total_admins = Utilisateur.objects.filter(role='administrateur').count()

        # Préparation du JSON
        data = {
            "total_parent": total_parent,
            "total_eleves": total_eleves,
            "total_enseignants": total_enseignants,
            "total_chef": total_chef,
            "total_censeur": total_censeur,
            "total_caissier": total_caissier,
            "total_administrateur": total_admins,
            "total_users": total_parent + total_eleves + total_enseignants + total_chef + total_censeur + total_caissier + total_admins
    }

        return Response(data)

@receiver(post_save, sender=ProfilEnseignant)
def envoyer_matricule_par_email(sender, instance, created, **kwargs):
    if created:
        enseignant = instance.enseignant
        email_dest = getattr(enseignant, 'email', None)

        if email_dest:
            sujet = "Votre matricule enseignant"
            message = (
                f"Bonjour {enseignant},\n\n"
                f"Votre profil enseignant a été créé avec succès.\n"
                f"Votre matricule est : {instance.matricule}\n\n"
                "Veuillez le conserver précieusement."
            )
            send_mail(
                sujet,
                message,
                'noreply@tonapp.com',
                [email_dest],
                fail_silently=False,
            )

class UtilisateurViewSet(viewsets.ModelViewSet):
    queryset = Utilisateur.objects.all()
    serializer_class = UtilisateurSerializer  # ✅
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]
