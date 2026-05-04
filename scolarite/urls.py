from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import CoursViewSet, CoefficientViewSet, DemandeViewSet, InscriptionViewSet, TrancheViewSet, ClasseViewSet ,EnseignantViewSet , SeanceViewSet ,EleveCreateViewSet , ELeveListView,PaiementViewSet,planViewSet,FraisViewSet,plans_par_etablissement,EcheanceViewSet
router = DefaultRouter()
router.register(r'classes', ClasseViewSet)
router.register(r'cours', CoursViewSet)
router.register(r'coefficients', CoefficientViewSet)
router.register(r'demandes', DemandeViewSet)
router.register(r'inscriptions', InscriptionViewSet)
router.register(r'enseignants', EnseignantViewSet)
router.register(r'seances', SeanceViewSet)
router.register(r'eleves', EleveCreateViewSet,basename='eleve')
router.register(r'eleve-list', ELeveListView,basename='eleve_list')
router.register(r'plans',planViewSet,basename='plan')
router.register(r'frais', FraisViewSet,basename='frais')
router.register(r'paiement', PaiementViewSet,basename='paiement')
router.register(r'echeance',EcheanceViewSet,basename='echeance')
# Removed EleveViewSet registration from scolarite/urls.py
router.register(r'tranches', TrancheViewSet)

from .views import StatsView,ImporterElevesView # Import StatsView

urlpatterns = [
    path('', include(router.urls)),
    path('plans/<int:etablissement_id>/', plans_par_etablissement, name='plans_par_etablissement'),
    path('stats/', StatsView.as_view(), name='stats'),
    path('tranches/generate_quittance/', TrancheViewSet.as_view({'post': 'generate_quittance'}), name='tranche-generate-quittance'),
    path('importer-eleves/', ImporterElevesView.as_view(), name='importer-eleves'),
]
