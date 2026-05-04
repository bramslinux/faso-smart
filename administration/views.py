from rest_framework import viewsets,status
from rest_framework.response import Response
from .models import Etablissement, Periode , Classe, Salle
from .serializers import EtablissementSerializer, PeriodeSerializer, ClasseSerializer,  SalleSerializer , SouscriptionEtablissement , SouscriptionEtablissementSerializer,SalleListSerializer
from .permissions import EstChefEtablissement
from rest_framework.permissions import AllowAny,IsAuthenticated
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework import serializers
from rest_framework.decorators import action
from utilisateurs.models import ProfilEnseignant,ChefEtablissement
from utilisateurs.serializers import UtilisateurSerializer
from utilisateurs.models import Utilisateur
from django.conf import settings
from rest_framework.decorators import api_view, permission_classes
from django.views.decorators.csrf import csrf_exempt
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
import json
import requests
import logging
from django.shortcuts import render
from django.http import HttpResponse
from io import BytesIO
from administration.utils import generer_recu_paiement
import os
from django.shortcuts import get_object_or_404
class EtablissementViewSet(viewsets.ModelViewSet):
    queryset = Etablissement.objects.all()
    serializer_class = EtablissementSerializer
    permission_classes = [AllowAny]

# ------------------- ViewSet -------------------
class PeriodeViewSet(viewsets.ModelViewSet):
    queryset = Periode.objects.all()
    serializer_class = PeriodeSerializer
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_queryset(self):
        user = self.request.user

        if hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
            return Periode.objects.filter(etablissement=etablissement)

        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
            return Periode.objects.filter(etablissement=etablissement)

        return Periode.objects.none()

    def perform_create(self, serializer):
        """
        Lors de la création, on force l'établissement à celui du chef connecté
        """
        user = self.request.user
        etablissement = None

        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
        else:
            raise serializers.ValidationError("Seul le chef d'établissement peut créer une période.")

        serializer.save(etablissement=etablissement)

class ClasseViewSet(viewsets.ModelViewSet):
    queryset = Classe.objects.all()
    serializer_class = ClasseSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user

        if hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
            return Classe.objects.filter(etablissement=etablissement)
        
        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
            return Classe.objects.filter(etablissement=etablissement)
            
        if hasattr(user, 'eleve'):
            request = self.request
            etab_id = request.query_params.get('etablissement_id')
        
        if hasattr(user, 'eleve'):
            request = self.request
            etab_id = request.query_params.get('etablissement_id') 
             # ex: /api/classes/?etablissement=3

            if etab_id:
                return Classe.objects.filter(etablissement_id=etab_id)
           

        return Classe.objects.all()

    def perform_create(self, serializer):
        user = self.request.user

        # Récupérer l'établissement automatiquement
        etablissement = None
        if hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
        elif hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement

        if etablissement is not None:
            serializer.save(etablissement=etablissement)
        else:
            # Optionnel : lever une erreur si pas d'établissement
            raise PermissionError("Impossible de déterminer l'établissement de l'utilisateur.")
    
logger = logging.getLogger(__name__)
class SalleViewSet(viewsets.ModelViewSet):
    queryset = Salle.objects.all()
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_serializer_class(self):
        if self.action == 'create':
            return SalleSerializer
        return SalleListSerializer

    def get_queryset(self):
        user = self.request.user
        if hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
            return Salle.objects.filter(classe__etablissement=etablissement)
        
        elif hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
            return Salle.objects.filter(classe__etablissement=etablissement)
        
        elif hasattr(user, 'enseignant'):
            # Récupérer le profil de l'enseignant
            try:
                profil = ProfilEnseignant.objects.get(enseignant=user)
                etablissement = profil.etablissement
                return Salle.objects.filter(classe__etablissement=etablissement)
            except ProfilEnseignant.DoesNotExist:
                return Salle.objects.none()
        return Salle.objects.all()

    def create(self, request, *args, **kwargs):
        user = request.user
        etablissement = None
        

        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement

        if not etablissement:
            return Response(
                {"error": "Utilisateur non autorisé pour créer une salle."},
                status=status.HTTP_403_FORBIDDEN
            )

        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        # Vérifier que la classe appartient bien à l'établissement du chef
        classe = serializer.validated_data['classe']
        if classe.etablissement != etablissement:
            return Response(
                {"error": "La classe choisie n'appartient pas à votre établissement."},
                status=status.HTTP_400_BAD_REQUEST
            )

        salle = serializer.save()
        output_serializer = SalleListSerializer(salle)
        return Response({
            "message": "Salle créée avec succès !",
            "salle": output_serializer.data
        }, status=status.HTTP_201_CREATED)



def receipt_page(request):
        token = request.GET.get("token")
        # Récupérer la souscription
        souscription = get_object_or_404(SouscriptionEtablissement, invoice_token=token)
        
        # Vérifier le statut si nécessaire
        context = {
            'souscription': souscription,
            #'token': token,
            'status': souscription.statut,
            'code': souscription.code_souscription,
            'expires_at': souscription.expires_at,
           # 'recu_pdf': souscription.recu_pdf.url if souscription.recu_pdf else None
        }
        return render(request, 'administration/recu_paiement.html', context)
# ===============================================
    
class UtilisateurViewSet(viewsets.ModelViewSet):
    queryset = Utilisateur.objects.all()
    serializer_class = UtilisateurSerializer
    permission_classes = [AllowAny]  # accès basé sur rôle

    def get_queryset(self):
        user = self.request.user
        # Un chef ne peut voir que les utilisateurs de son établissement
        if user.role == 'chef':
            return Utilisateur.objects.filter(souscription__etablissement__souscriptions__chef=user)
        # Administrateur voit tous
        if user.is_superuser:
            return Utilisateur.objects.all()
 
class SouscriptionEtablissementViewSet(viewsets.ModelViewSet):
    queryset = SouscriptionEtablissement.objects.all()
    serializer_class = SouscriptionEtablissementSerializer
    permission_classes = [AllowAny]

    # -----------------------------
    # 🔹 1️⃣ INITIER UN PAIEMENT
    # -----------------------------
    @action(detail=False, methods=['post'], url_path='initier-paiement', permission_classes=[AllowAny])
    def initier_paiement(self, request):
        """
        Initialise un paiement PayDunya pour une souscription.
        """
        data = request.data
        code_etab = data.get("code_etablissement")
        email = data.get("email")
        password = data.get("password")

        # Vérifier le mode test
        if settings.PAYDUNYA.get("MODE") != "test":
            return Response(
                {"error": "Le mode PayDunya est en LIVE. Passez en TEST pour les essais."}, 
                status=status.HTTP_400_BAD_REQUEST
            )

        # Vérifier l'établissement
        try:
            etablissement = Etablissement.objects.get(code_etablissement=code_etab)
        except Etablissement.DoesNotExist:
            return Response(
                {"error": "Établissement introuvable"}, 
                status=status.HTTP_404_NOT_FOUND
            )

        # Vérifier le chef d'établissement
        try:
            chef = ChefEtablissement.objects.get(email=email)
        except ChefEtablissement.DoesNotExist:
            return Response(
                {"error": "Chef d'établissement introuvable. Veuillez créer un compte avant de continuer."},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Vérifier le mot de passe
        if not chef.check_password(password):
            return Response(
                {"error": "Mot de passe incorrect"}, 
                status=status.HTTP_401_UNAUTHORIZED
            )

        # Créer la souscription (non payée pour l'instant)
        souscription = SouscriptionEtablissement.objects.create(
            chef=chef,
            etablissement=etablissement,
            montant=20000,
            statut='pending'   # montant fixe ou dynamique selon votre business
        )

        # Préparer la requête PayDunya
        headers = {
            'PAYDUNYA-MASTER-KEY': settings.PAYDUNYA["MASTER_KEY"],
            'PAYDUNYA-PRIVATE-KEY': settings.PAYDUNYA["PRIVATE_KEY"],
            'PAYDUNYA-TOKEN': settings.PAYDUNYA["TOKEN"],
            'Content-Type': 'application/json',
        }

        payload = {
            "invoice": {
                "total_amount": souscription.montant,
                "description": f"Souscription pour {etablissement.nom}",
               "custom_data": {
            "payer_email": chef.email,
             "code_souscription": souscription.code_souscription
    }
            },
            "store": {
                "name": "SchoolApp",
                "tagline": "Souscription établissement"
            },
            "actions": {
              #  "cancel_url": f"{settings.FRONTEND_URL}/administration/paiement-annule",
                "return_url": f"{settings.FRONTEND_URL}/administration/recu/"
            },
            "callback_url": settings.PAYDUNYA["IPN_URL"]
        }

        try:
            response = requests.post(
                "https://app.paydunya.com/sandbox-api/v1/checkout-invoice/create",
                headers=headers,
                data=json.dumps(payload),
                timeout=30
            )
            res = response.json()
            print("Réponse PayDunya:", res)

            if res.get("response_code") == "00":
                souscription.invoice_token = res.get("token")
                token_pay = res["token"]  # ✅ récupère le token
                souscription.invoice_token = token_pay
                souscription.save(update_fields=['invoice_token'])
                return_url = f"{settings.FRONTEND_URL}/administration/recu/?token={token_pay}"
                
                return Response({
                    "retrun_url":return_url,
                     "success": True,
                    "redirect_url": res.get("response_text"),
                    "message": "Paiement initié avec succès",
                    "token": res.get("token"),
                    "code_souscription": souscription.code_souscription,
                    "statut": "pending",   
                },status=status.HTTP_200_OK)
              
            else:
                # Supprimer la souscription non payée en cas d'erreur
                souscription.delete()
                return Response(
                    {"error": res.get("description", "Erreur PayDunya")}, 
                    status=status.HTTP_400_BAD_REQUEST
                )

        except requests.exceptions.RequestException as e:
            # Supprimer la souscription en cas d'erreur réseau
            souscription.delete()
            return Response(
                {"error": f"Erreur de connexion à PayDunya: {str(e)}"}, 
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
        except Exception as e:
            souscription.delete()
            return Response(
                {"error": f"Erreur interne: {str(e)}"}, 
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )
    
        # -----------------------------
    # 🔹 2️⃣ CALLBACK PAYDUNYA (Webhook interne - Optionnel)
    # -----------------------------
    @action(detail=False, methods=['post'], url_path='paiement-callback', permission_classes=[AllowAny])
    def paiement_callback(self, request):
        """
        Reçoit la notification PayDunya après paiement.
        Met à jour la souscription et génère le code de souscription.
        Note: Cette méthode est rarement utilisée car PayDunya utilise l'IPN externe.
        """
        try:
            data = request.data
            token = data.get("invoice", {}).get("token") or data.get("token")
            status_paiement = data.get("invoice", {}).get("status") or data.get("status")

            if not token:
                return Response(
                    {"error": "Token manquant"}, 
                    status=status.HTTP_400_BAD_REQUEST
                )

            souscription = SouscriptionEtablissement.objects.filter(invoice_token=token).first()
            if not souscription:
                return Response(
                    {"error": "Souscription non trouvée"}, 
                    status=status.HTTP_404_NOT_FOUND
                )

            # Paiement validé
            if status_paiement == "completed" and not souscription.paye:
                souscription.activer_apres_paiement(duree_jours=365)

                return Response({
                    "success": True,
                    "message": "Paiement confirmé avec succès.",
                    "code_souscription": souscription.code_souscription,
                    "etablissement": souscription.etablissement.nom,
                    "chef": souscription.chef.email,
                    "montant": float(souscription.montant),
                    "date_souscription": souscription.date_souscription,
                    "expires_at": souscription.expires_at
                }, status=status.HTTP_200_OK)

            elif status_paiement == "cancelled":
                return Response(
                    {"error": "Paiement annulé"}, 
                    status=status.HTTP_400_BAD_REQUEST
                )

            return Response(
                {"message": "Aucune mise à jour effectuée", "status": status_paiement}, 
                status=status.HTTP_200_OK
            )

        except Exception as e:
            return Response(
                {"error": f"Erreur lors du traitement: {str(e)}"}, 
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    # -----------------------------
    # 🔹 3️⃣ CHECK ABONNEMENT ACTIF
    # -----------------------------
    @action(detail=False, methods=['get'], url_path='check-chef-subscription', permission_classes=[IsAuthenticated])
    def check_chef_subscription(self, request):
        """
        Vérifie si le chef connecté a une souscription active.
        """
        try:
            chef_id = request.user.id
            souscription = SouscriptionEtablissement.objects.filter(
                chef_id=chef_id,
                paye=True
            ).order_by('-date_souscription').first()

            if not souscription:
                return Response({
                    "has_subscription": False,
                    "is_active": False,
                    "message": "Aucune souscription trouvée"
                }, status=status.HTTP_200_OK)

            est_expiree = souscription.est_expiree()
            est_active = souscription.paye and not est_expiree

            return Response({
                "has_subscription": True,
                "is_active": est_active,
                "is_expired": est_expiree,
                "code_souscription": souscription.code_souscription,
                "expires_at": souscription.expires_at,
                "date_souscription": souscription.date_souscription,
                "montant": float(souscription.montant),
                "etablissement": {
                    "id": souscription.etablissement.id,
                    "nom": souscription.etablissement.nom,
                    "code_etablissement": souscription.etablissement.code_etablissement
                }
            }, status=status.HTTP_200_OK)

        except Exception as e:
            return Response(
                {"error": f"Erreur lors de la vérification: {str(e)}"}, 
                status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    # -----------------------------
    # 🔹 4️⃣ VÉRIFIER UN CODE
    # -----------------------------
    @action(detail=False, methods=['post'], url_path='verify-code', permission_classes=[AllowAny])
    def verify_code(self, request):
        """
        Vérifie un code de souscription.
        """
        code = request.data.get('code_souscription')
        
        if not code:
            return Response(
                {"success": False, "message": "Code requis"}, 
                status=status.HTTP_400_BAD_REQUEST
            )

        try:
            souscription = SouscriptionEtablissement.objects.get(
                code_souscription=code.upper().strip()
            )

            if souscription.statut != 'completed':
                return Response({
                    "success": False, 
                    "message": "Souscription non confirmer"
                }, status=status.HTTP_200_OK)
            
            if souscription.est_expiree():
                return Response({
                    "success": False,
                    "message": f"Code expiré depuis le {souscription.expires_at.strftime('%d/%m/%Y à %H:%M')}"
                }, status=status.HTTP_200_OK)

            return Response({
                "success": True,
                "message": "Code valide",
                "data": {
                    "id": souscription.id,
                    "chef_email": souscription.chef.email,
                    "etablissement_nom": souscription.etablissement.nom,
                    "code_etablissement": souscription.etablissement.code_etablissement,
                    "code_souscription": souscription.code_souscription,
                    "date_souscription": souscription.date_souscription,
                    "expires_at": souscription.expires_at,
                    "montant": float(souscription.montant),
                    "est_active": True
                }
            }, status=status.HTTP_200_OK)

        except SouscriptionEtablissement.DoesNotExist:
            return Response({
                "success": False, 
                "message": "Code introuvable"
            }, status=status.HTTP_200_OK)
        except Exception as e:
            return Response({
                "success": False, 
                "message": f"Erreur: {str(e)}"
            }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

    


def receipt_page(request):
        token = request.GET.get("token")
        # Récupérer la souscription
        souscription = get_object_or_404(SouscriptionEtablissement, invoice_token=token)
        
        # Vérifier le statut si nécessaire
        context = {
            'souscription': souscription,
            #'token': token,
            'status': souscription.statut,
            'code': souscription.code_souscription,
            'expires_at': souscription.expires_at,
           # 'recu_pdf': souscription.recu_pdf.url if souscription.recu_pdf else None
        }
        return render(request, 'administration/recu_paiement.html', context)
# ===============================================
# 🔹 IPN PayDunya (Webhook externe)
# ===============================================
# administration/views.py

import json
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.conf import settings
import requests

@csrf_exempt
def ipn_souscription(request):
    if request.method == "POST":
        print("🔔 IPN PAYDUNYA REÇU (URL-encoded)")

        # ✅ Extraction directe depuis request.POST
        token = request.POST.get('data[invoice][token]')
        status_paiement = request.POST.get('data[status]')

        print(f"🔑 Token: {token}")
        print(f"📊 Statut: {status_paiement}")

        if not token:
            return JsonResponse({"error": "Token manquant"}, status=400)

        souscription = SouscriptionEtablissement.objects.filter(invoice_token=token).first()
        if not souscription:
            return JsonResponse({"error": "Souscription introuvable"}, status=404)

        if status_paiement == "completed" and souscription.statut == 'pending':
            souscription.activer_apres_paiement(duree_jours=365)
            print("✅ Souscription activée !")
            return JsonResponse({
                "success": True,
                "code_souscription": souscription.code_souscription
            })

        return JsonResponse({"message": "Aucune action nécessaire"})

    return JsonResponse({"message": "Méthode non autorisée"}, status=405)

# Dans SouscriptionEtablissementViewSet
@action(detail=False, methods=['post'], url_path='verifier-statut-paiement', permission_classes=[AllowAny])
def verifier_statut_paiement(self, request):
    """
    Vérifie le statut du paiement directement auprès de PayDunya.
    Utilisé quand l'IPN ne fonctionne pas (sandbox).
    """
    token = request.data.get('token')
    
    if not token:
        return Response({
            "error": "Token requis"
        }, status=status.HTTP_400_BAD_REQUEST)
    
    # Trouver la souscription
    souscription = SouscriptionEtablissement.objects.filter(
        invoice_token=token
    ).first()
    
    if not souscription:
        return Response({
            "error": "Souscription introuvable"
        }, status=status.HTTP_404_NOT_FOUND)
    
    # Si déjà payée, retourner les infos
    if souscription.paye and souscription.statut == 'completed':
        # Générer l'URL du reçu si elle existe
        url_recu = None
        if hasattr(souscription, 'recu_paiement') and souscription.recu_paiement:
            url_recu = f"{settings.MEDIA_URL}{souscription.recu_paiement}"
        
        return Response({
            "success": True,
            "deja_valide": True,
            "message": "✅ Souscription déjà activée",
            "code_souscription": souscription.code_souscription,
            "statut": souscription.statut,
            "date_activation": souscription.date_souscription,
            "expires_at": souscription.expires_at,
            "recu_pdf": url_recu,
        })
    
    # ✅ VÉRIFIER AUPRÈS DE PAYDUNYA
    headers = {
        'PAYDUNYA-MASTER-KEY': settings.PAYDUNYA["MASTER_KEY"],
        'PAYDUNYA-PRIVATE-KEY': settings.PAYDUNYA["PRIVATE_KEY"],
        'PAYDUNYA-TOKEN': settings.PAYDUNYA["TOKEN"],
    }
    
    try:
        print(f"🔍 Vérification PayDunya pour token: {token}")
        
        # API de confirmation PayDunya - Suppression de l'espace dans l'URL
        response = requests.get(
            f"https://app.paydunya.com/sandbox-api/v1/checkout-invoice/confirm/{token}",
            headers=headers,
            timeout=15
        )
        
        result = response.json()
        print("📊 Réponse PayDunya:", result)
        
        # Vérifier le statut
        paydunya_status = result.get('status') or result.get('response_code')
        
        if paydunya_status == 'completed' or result.get('response_code') == '00':
            if souscription.statut == 'pending':
                print("💰 Activation de la souscription...")
                
                # Générer le reçu de paiement
                try:
                    from .utils import generer_recu_paiement  # Ajustez l'import selon votre structure
                    chemin_pdf = generer_recu_paiement(souscription)
                    url_recu = f"{settings.MEDIA_URL}recus/{os.path.basename(chemin_pdf)}"
                except Exception as e:
                    print(f"⚠️ Erreur lors de la génération du reçu: {str(e)}")
                    url_recu = None
                
                # Activer la souscription
                souscription.activer_apres_paiement(duree_jours=365)
                
                return Response({
                    "success": True,
                    "message": "✅ Paiement confirmé par PayDunya !",
                    "code_souscription": souscription.code_souscription,
                    "statut": souscription.statut,
                    "date_activation": souscription.date_souscription,
                    "expires_at": souscription.expires_at,
                    "est_valide": souscription.est_valide(),
                    "recu_pdf": url_recu,
                })
            else:
                return Response({
                    "success": True,
                    "message": "Déjà activée",
                    "code_souscription": souscription.code_souscription,
                    "statut": souscription.statut
                })
        
        # Paiement non confirmé
        return Response({
            "success": False,
            "message": "Paiement non encore confirmé",
            "statut_paydunya": paydunya_status,
            "statut_local": souscription.statut,
            "details": result
        })
        
    except requests.exceptions.RequestException as e:
        print(f"❌ Erreur réseau PayDunya: {str(e)}")
        return Response({
            "error": f"Erreur de connexion à PayDunya: {str(e)}"
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
    except Exception as e:
        print(f"❌ Erreur: {str(e)}")
        import traceback
        traceback.print_exc()
        return Response({
            "error": f"Erreur: {str(e)}"
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

def paiement_valide(request):
    """Page affichée après un paiement réussi."""
    token = request.GET.get('token', '')

    souscription = SouscriptionEtablissement.objects.filter(invoice_token=token).first()
    if souscription:
        print("✅ Souscription trouvée :", souscription.code_souscription, "| Statut :", souscription.statut)
    else:
        print("❌ Aucune souscription pour ce token")
    
    print("🔽 Contexte envoyé au template :")
    print({
    'etablissement': souscription.etablissement.nom,
    'montant': souscription.montant,
    'statut': souscription.get_statut_display(),
    'code_souscription': souscription.code_souscription,
})
    context = {
        'token': token,
        'message': 'Paiement en cours de vérification...',
        'frontend_url': settings.FRONTEND_URL
    }
    
    return render(request, 'administration/paiement_valide.html', context)


def paiement_annule(request):
    """Page affichée après un paiement annulé."""
    token = request.GET.get('token', '')
    
    context = {
        'token': token,
        'message': 'Paiement annulé',
        'frontend_url': settings.FRONTEND_URL
    }
    
    return render(request, 'administration/paiement_annule.html', context)



# ===============================================
# 🔹 Vérification d'un code de souscription
# ===============================================
@api_view(['POST'])
@permission_classes([AllowAny])
def verifier_code_souscription(request):
    """
    Vérifie un code de souscription avec le code établissement.
    """
    code = request.data.get("code_souscription")
    code_etab = request.data.get("code_etablissement")

    if not code or not code_etab:
        return Response(
            {"valide": False, "detail": "Paramètres manquants"}, 
            status=status.HTTP_400_BAD_REQUEST
        )

    try:
        souscription = SouscriptionEtablissement.objects.get(
            code_souscription=code.upper().strip(),
            etablissement__code_etablissement=code_etab
        )
        
        if not souscription.paye:
            return Response({
                "valide": False, 
                "detail": "Paiement non confirmé"
            })
        
        if souscription.est_expiree():
            return Response({
                "valide": False,
                "detail": f"Souscription expirée le {souscription.expires_at.strftime('%d/%m/%Y')}"
            })

        return Response({
            "valide": True,
            "chef_id": souscription.chef.id,
            "etablissement_id": souscription.etablissement.id,
            "nom_etablissement": souscription.etablissement.nom,
            "code_souscription": souscription.code_souscription,
            "date_souscription": souscription.date_souscription,
            "expires_at": souscription.expires_at,
            "montant": float(souscription.montant)
        })
        
    except SouscriptionEtablissement.DoesNotExist:
        return Response({
            "valide": False, 
            "detail": "Code incorrect ou établissement non correspondant"
        })
    except Exception as e:
        return Response({
            "valide": False,
            "detail": f"Erreur: {str(e)}"
        }, status=status.HTTP_500_INTERNAL_SERVER_ERROR)
    
