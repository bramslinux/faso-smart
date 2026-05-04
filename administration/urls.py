from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import EtablissementViewSet, PeriodeViewSet , ClasseViewSet,  SalleViewSet , UtilisateurViewSet , SouscriptionEtablissementViewSet ,ipn_souscription,verifier_code_souscription,paiement_annule,paiement_valide,receipt_page

router = DefaultRouter()
router.register(r'etablissements', EtablissementViewSet,basename='etablissement')
router.register(r'periodes', PeriodeViewSet)
router.register(r'classes', ClasseViewSet, basename='classe')
router.register(r'salles', SalleViewSet, basename='salle')
router.register(r'utilisateurs', UtilisateurViewSet, basename='utilisateur')
router.register(r'souscriptions',SouscriptionEtablissementViewSet , basename='souscription')

urlpatterns = [
    # 1️⃣ Vos routes personnalisées (ordre important)
    path('souscriptions/ipn/', ipn_souscription, name='ipn_souscription'),
    path('verifier-code/', verifier_code_souscription, name='verifier-code'),
    path('souscriptions/initier_paiement/', SouscriptionEtablissementViewSet.as_view({'post': 'initier_paiement'}), name='initier-paiement'),
    path('paiement-valide/', paiement_valide, name='paiement_valide'),
    path('paiement-annule/', paiement_annule, name='paiement_annule'),
    path('recu/', receipt_page, name='recu'),
    # 2️⃣ Le router (toujours en dernier)
    path('', include(router.urls)),
]