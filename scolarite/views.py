
from rest_framework.views import APIView
from rest_framework.response import Response
from rest_framework.decorators import api_view
from rest_framework import viewsets
from .models import Cours, Coefficient, Demande, Inscription, Tranche,echeance,fraisScoalaire,paiement,planPaiment
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from rest_framework import viewsets, serializers
from rest_framework.permissions import IsAuthenticated
from rest_framework_simplejwt.authentication import JWTAuthentication
from .models import Cours, Coefficient, Demande, Inscription, Tranche 

from .serializers import CoursSerializer, CoefficientSerializer, DemandeSerializer, InscriptionSerializer, TrancheSerializer, ClasseSerializer , EnseignantSerializer , SeanceSerializer , EleveSerializer,echeanceSerializer,planSerializer,paiementSerializer,fraisSerializer
from utilisateurs.models import Enseignant,Eleve
from administration.models import Classe ,Salle,Periode
from administration.serializers import EtablissementSerializer
from pedagogie.models import Seance
import random
import string
import pandas as pd
from django.db import transaction
from utilisateurs.models import Utilisateur


def generate_matricule():
    return 'AE' + ''.join(random.choices(string.digits, k=6))


# Removed Eleve import and EleveSerializer import from scolarite/views.py

class ClasseViewSet(viewsets.ModelViewSet):
    queryset = Classe.objects.all()
    
    serializer_class = ClasseSerializer

class CoursViewSet(viewsets.ModelViewSet):
    queryset = Cours.objects.all()
    serializer_class = CoursSerializer
    permission_classes = [IsAuthenticated]
    authentication_classes = [JWTAuthentication]

    def get_queryset(self):
        """
        Filtrer les cours selon l'établissement du chef ou du censeur connecté
        """
        user = self.request.user

        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
            print(f"[CoursViewSet] Chef connecté - établissement: {etablissement}")
            return Cours.objects.filter(etablissement=etablissement)

        if hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
            print(f"[CoursViewSet] Censeur connecté - établissement: {etablissement}")
            return Cours.objects.filter(etablissement=etablissement)

        print("[CoursViewSet] Aucun établissement trouvé pour l'utilisateur.")
        return Cours.objects.none()

    def perform_create(self, serializer):
        """
        Lors de la création d’un cours, on assigne automatiquement
        l’établissement de l’utilisateur connecté.
        """
        user = self.request.user
        etablissement = None

        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
        elif hasattr(user, 'censeur'):
            etablissement = user.censeur.etablissement
        else:
            raise serializers.ValidationError("Vous n'êtes pas autorisé à créer un cours.")

        print(f"[CoursViewSet] Création d’un cours pour l’établissement: {etablissement}")
        serializer.save(etablissement=etablissement)

class CoefficientViewSet(viewsets.ModelViewSet):
    queryset = Coefficient.objects.all()
    serializer_class = CoefficientSerializer

class DemandeViewSet(viewsets.ModelViewSet):
    queryset = Demande.objects.all()
    serializer_class = DemandeSerializer

    def get_queryset(self):
        user = self.request.user
      
        if hasattr(user, 'eleve'):
            eleve = Eleve.objects.get(pk=user.pk) 
            return Demande.objects.filter(eleve=eleve)

        if hasattr(user, 'caissier'):
            etab = user.caissier.etablissement
            return Demande.objects.filter(niveau__etablissement=etab)
        
        return Demande.objects.all()

    @action(detail=True, methods=['get'])
    def consulter(self, request, pk=None):
        """Permet au chef de voir les détails d’une demande"""
        demande = self.get_object()
        return Response({
            "eleve": str(demande.eleve),
            "etablissement": str(demande.etablissement),
            "statut": demande.statut,
            "date_demande": demande.date_demande,
            "classes_disponibles": DemandeSerializer(demande).get_classes_disponibles(demande)
        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'])
    def valider(self, request, pk=None):
        """Validation de la demande + création de l’ancien élève avec salle attribuée"""
        demande = self.get_object()

        if demande.statut != "en_attente":
            return Response({"error": "Cette demande a déjà été traitée."}, status=status.HTTP_400_BAD_REQUEST)


        # Création de l'ancien élève

        demande.statut = "acceptee"
        demande.save()

        return Response({
            "status": demande.statut,

        }, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'])
    def rejeter(self, request, pk=None):
        """Rejeter une demande"""
        demande = self.get_object()
        if demande.statut != "en_attente":
            return Response({"error": "Cette demande a déjà été traitée."}, status=status.HTTP_400_BAD_REQUEST)
        demande.statut = "refusee"
        demande.save()
        return Response({"status": "Demande rejetée"}, status=status.HTTP_200_OK)

class InscriptionViewSet(viewsets.ModelViewSet):
    queryset = Inscription.objects.all()
    serializer_class = InscriptionSerializer

    def get_queryset(self):
        user = self.request.user

        # 🔹 Si l'utilisateur est un chef d'établissement
        if hasattr(user, 'chefetablissement'):
            etablissement = user.chefetablissement.etablissement
            return Inscription.objects.filter(periode__etablissement=etablissement)
        else:
            queryset = Inscription.objects.all()

        # 🔹 Application des filtres éventuels
        salle_id = self.request.query_params.get('salle')
        eleve_id = self.request.query_params.get('eleve')

        if salle_id:
            queryset = queryset.filter(salle_id=salle_id)
        if eleve_id:
            queryset = queryset.filter(eleve_id=eleve_id)

        return queryset


    @action(detail=True, methods=['post'])
    def validate(self, request, pk=None):
        inscription = self.get_object()
        inscription.statut = 'validee'
        inscription.save()
        return Response({'status': 'inscription validated'}, status=status.HTTP_200_OK)

    @action(detail=True, methods=['post'])
    def reject(self, request, pk=None):
        inscription = self.get_object()
        inscription.statut = 'refusee'
        inscription.save()
        return Response({'status': 'inscription rejected'}, status=status.HTTP_200_OK)


    # mothode  pour retourner la liste des etablissment par eleve : 

    @action(detail=False, methods=['get'], url_path='etablissements-eleve')
    def etablissements_par_eleve(self, request):
        """
        Retourne la liste des établissements où l'élève connecté est inscrit
        """
        user = request.user
        if not hasattr(user, 'eleve'):
            return Response({'error': "L'utilisateur n'est pas un élève."}, status=400)

        eleve = user.eleve
        inscriptions = Inscription.objects.filter(eleve=eleve).select_related('periode__etablissement')

        etablissements = []
        for ins in inscriptions:
            etab = ins.periode.etablissement
            if etab not in etablissements:
                etablissements.append(etab)

        serializer = EtablissementSerializer(etablissements, many=True)
        return Response(serializer.data, status=200)


from django.db.models import Count
from utilisateurs.models import Eleve
from administration.models import Etablissement

class TrancheViewSet(viewsets.ModelViewSet):
    queryset = Tranche.objects.all()
    serializer_class = TrancheSerializer

    @action(detail=False, methods=['post'])
    def generate_quittance(self, request):
        inscription_id = request.data.get('inscription_id')
        date_paiement = request.data.get('date_paiement')
        mode_paiement = request.data.get('mode_paiement')
        status = request.data.get('status', 'payee') # Default status

        if not all([inscription_id, date_paiement, mode_paiement]):
            return Response({'error': 'Missing required fields'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            inscription = Inscription.objects.get(id=inscription_id)
        except Inscription.DoesNotExist:
            return Response({'error': 'Inscription not found'}, status=status.HTTP_404_NOT_FOUND)

        tranche = Tranche.objects.create(
            inscription=inscription,
            date_paiement=date_paiement,
            mode_paiement=mode_paiement,
            status=status
        )
        serializer = self.get_serializer(tranche)
        return Response(serializer.data, status=status.HTTP_201_CREATED)


class StatsView(APIView):
    def get(self, request, format=None):
        total_cours = Cours.objects.count()
        total_classes = Classe.objects.count()
        
        demandes_par_statut = Demande.objects.values('statut').annotate(count=Count('id'))
        inscriptions_par_statut = Inscription.objects.values('statut').annotate(count=Count('id'))
        
        total_eleves = Eleve.objects.count()
        total_anciens_eleves = Eleve.objects.count()
        total_etablissements = Etablissement.objects.count()

        data = {
            'total_cours': total_cours,
            'total_classes': total_classes,
            'demandes_par_statut': list(demandes_par_statut),
            'inscriptions_par_statut': list(inscriptions_par_statut),
            'total_eleves': total_eleves,
            'total_anciens_eleves': total_anciens_eleves,
            'total_etablissements': total_etablissements,
        }
        return Response(data)


class EnseignantViewSet(viewsets.ModelViewSet):
    queryset = Enseignant.objects.all()
    serializer_class = EnseignantSerializer


class SeanceViewSet(viewsets.ModelViewSet):
    queryset = Seance.objects.all()
    serializer_class = SeanceSerializer


class EleveCreateViewSet(viewsets.ModelViewSet):
    queryset = Eleve.objects.all()
    serializer_class = EleveSerializer


class ELeveListView(viewsets.ModelViewSet):
    queryset = Eleve.objects.all()
    serializer_class = EleveSerializer

class EcheanceViewSet(viewsets.ModelViewSet):
    queryset = echeance.objects.all()
    serializer_class = echeanceSerializer

class PaiementViewSet(viewsets.ModelViewSet):
    queryset = paiement.objects.all()
    serializer_class = paiementSerializer


class FraisViewSet(viewsets.ModelViewSet):
    queryset = fraisScoalaire.objects.all()
    serializer_class = fraisSerializer

class planViewSet(viewsets.ModelViewSet):
    queryset = planPaiment.objects.all()
    serializer_class = planSerializer


@api_view(['GET'])
def plans_par_etablissement(request, etablissement_id=None):
    """
    Retourne les plans de paiement associés à un établissement.
    Si aucun ID n'est passé dans l'URL, on essaie de le lire depuis les paramètres GET.
    Exemple :
      /api/scolarite/plans/?etablissement_id=3
      ou
      /api/scolarite/plans/3/
    """
    # Récupération de l'ID d'établissement
    etablissement_id = etablissement_id or request.GET.get('etablissement_id')

    # Vérification
    if not etablissement_id:
        return Response(
            {"error": "Paramètre 'etablissement_id' manquant."},
            status=status.HTTP_400_BAD_REQUEST
        )

    try:
        etablissement_id = int(etablissement_id)
    except ValueError:
        return Response(
            {"error": "L'ID d'établissement doit être un entier valide."},
            status=status.HTTP_400_BAD_REQUEST
        )

    # Filtrage des plans
    plans = planPaiment.objects.filter(etablissement_id=etablissement_id)

    if not plans.exists():
        return Response(
            {"message": "Aucun plan trouvé pour cet établissement."},
            status=status.HTTP_200_OK
        )

    # Sérialisation
    data = [
        {
            "id": plan.id,
            "libele": getattr(plan, "libele", getattr(plan, "nom", "Sans nom")),
        }
        for plan in plans
    ]

    return Response(data, status=status.HTTP_200_OK)



class ImporterElevesView(APIView):

    def post(self, request, *args, **kwargs):
        fichier = request.FILES.get('file')
        if not fichier:
            return Response({'detail': 'Aucun fichier fourni.'}, status=status.HTTP_400_BAD_REQUEST)

        try:
            if fichier.name.endswith('.xlsx'):
                df = pd.read_excel(fichier)
            elif fichier.name.endswith('.csv'):
                df = pd.read_csv(fichier)
            else:
                return Response({'detail': 'Format non supporté (CSV ou XLSX uniquement).'},
                                status=status.HTTP_400_BAD_REQUEST)
        except Exception as e:
            return Response({'detail': f'Erreur lecture fichier : {e}'},
                            status=status.HTTP_400_BAD_REQUEST)

        # Les colonnes exigées dans le fichier
        colonnes_attendues = {'nom', 'prenom', 'email', 'salle', 'niveau', 'genre'}
        if not colonnes_attendues.issubset(df.columns):
            return Response({'detail': f'Colonnes requises : {", ".join(colonnes_attendues)}'},
                            status=status.HTTP_400_BAD_REQUEST)

        # Vérifie qu’il y a bien une valeur "M" ou "F" dans chaque ligne
        valeurs_invalides = df.loc[~df['genre'].astype(str).str.upper().isin(['M', 'F'])]
        if not valeurs_invalides.empty:
            erreurs_lignes = ", ".join(str(i + 2) for i in valeurs_invalides.index)  # +2 car Excel commence à la ligne 1 + en-tête
            return Response(
                {'detail': f"Valeurs de genre invalides (attendu 'M' ou 'F') aux lignes : {erreurs_lignes}"},
                status=status.HTTP_400_BAD_REQUEST
            )

        # Récupère l'établissement depuis l'utilisateur connecté
        if hasattr(request.user, 'chefetablissement'):
            etablissement = request.user.chefetablissement.etablissement
        if not etablissement:
            return Response({'detail': "Impossible de déterminer l'établissement de l'utilisateur."},
                            status=status.HTTP_400_BAD_REQUEST)

        plan_defaut = 1  # adapter selon ton système
        periode = Periode.objects.filter(etablissement=etablissement).first()
        if not periode:
            return Response({'detail': "Aucune période active trouvée."},
                            status=status.HTTP_400_BAD_REQUEST)

        resultats = []
        erreurs = []

        for _, row in df.iterrows():
            try:
                with transaction.atomic():
                    genre = str(row['genre']).strip().upper()

                    # Créer ou récupérer l'utilisateur
                    eleve, created = Utilisateur.objects.get_or_create(
                        email=row['email'],
                        defaults={
                            'nom': row['nom'],
                            'prenom': row['prenom'],
                            'role': 'eleve',
                            'is_active': True,
                            'is_staff': False,
                            'is_superuser': False,
                            'statut': True,
                            'password': None,  # mot de passe null par défaut
                            'genre': genre,
                        }
                    )

                    # Récupérer la classe correspondant au niveau
                    classe = Classe.objects.filter(etablissement=etablissement, id=row['niveau']).first()
                    if not classe:
                        raise Exception(f"Niveau '{row['niveau']}' introuvable dans l'établissement.")

                    # Récupérer une salle correspondant au nom fourni
                    salle = classe.salle.filter(nom=row['salle']).first()
                    if not salle:
                        raise Exception(f"Salle '{row['salle']}' introuvable pour ce niveau.")

                    data = {
                        'eleve': eleve.id,
                        'plan': plan_defaut,
                        'etablissement': etablissement.id,
                        'niveau': classe.id,
                    }

                    serializer = InscriptionSerializer(data=data, context={'request': request})
                    serializer.is_valid(raise_exception=True)
                    serializer.save()

                    resultats.append({
                        'eleve': f"{eleve.prenom} {eleve.nom}",
                        'niveau': row['niveau'],
                        'salle': salle.nom,
                        'genre': genre,
                        'statut': 'Inscrit avec succès'
                    })

            except Exception as e:
                erreurs.append({
                    'eleve': f"{row.get('prenom', '')} {row.get('nom', '')}",
                    'erreur': str(e)
                })

        return Response({
            'total': len(df),
            'inscriptions_réussies': len(resultats),
            'inscriptions_échouées': len(erreurs),
            'succès': resultats,
            'échecs': erreurs,
        }, status=status.HTTP_200_OK)




class StatsView(APIView):
    
            
    
    def get(self, request, format=None):

        user = self.request.user
        if hasattr(user, 'caissier'):
            etab = user.caissier.etablissement

        total_cours = Cours.objects.filter(etablissement=etab).count()

        total_classes = Classe.objects.filter(etablissement=etab).count()

        
        demandes_par_statut = Demande.objects.filter(niveau__etablissement=etab).values('statut').annotate(count=Count('id'))
        inscriptions_par_statut = Inscription.objects.filter(periode__etablissement=etab).values('statut').annotate(count=Count('id'))
        
        total_eleves = Inscription.objects.filter(periode__etablissement=etab).count()

        total_anciens_eleves = Inscription.objects.filter(periode__etablissement=etab).count()

        total_etablissements = Etablissement.objects.count()

        return Response( {
            'total_cours': total_cours,
            'total_classes': total_classes,
            'demandes_par_statut': list(demandes_par_statut),
            'inscriptions_par_statut': list(inscriptions_par_statut),
            'total_eleves': total_eleves,
            'total_anciens_eleves': total_anciens_eleves,
            'total_etablissements': total_etablissements,
        })
       