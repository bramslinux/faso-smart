from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import (
     EleveViewSet,
    ChefEtablissementViewSet, CaissierViewSet, CenseurViewSet,
    EnseignantViewSet, ParentViewSet, LoginJWTView,ProfilEnseignantViewSet,me,AdministrateurViewSet,lister_utilisateurs,modifier_fonctionnalite_utilisateur,FonctionnaliterViewSet,stats_overview
,UtilisateurViewSet
)

router = DefaultRouter()
#router.register(r'utilisateurs', UtilisateurViewSet)
router.register(r'eleves', EleveViewSet)

router.register(r'chefs-etablissement', ChefEtablissementViewSet)
router.register(r'caissiers', CaissierViewSet)
router.register(r'censeurs', CenseurViewSet)
router.register(r'enseignants', EnseignantViewSet)
router.register(r'parents', ParentViewSet)
router.register(r'profilEnseignant', ProfilEnseignantViewSet)
router.register(r'administrateurs', AdministrateurViewSet)
router.register(r'fonctionnalites',FonctionnaliterViewSet)
router.register(r'utilisateurs',UtilisateurViewSet,basename='user')

urlpatterns = [
    path('', include(router.urls)),
    path('login/', LoginJWTView.as_view(), name='login-jwt'),
    path('lister_utilisateurs/', lister_utilisateurs, name='lister_utilisateurs'),
    path('modifier_fonctionnalite_utilisateur/', modifier_fonctionnalite_utilisateur, name='modifier_fonctionnalite_utilisateur'),
    path('me/', me, name='me'),  # JWT login
    path('stats/overview/', stats_overview, name='stats_overview'),
]
