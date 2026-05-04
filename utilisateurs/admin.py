from django.contrib import admin
from .models import Utilisateur, Fonctionnalite

@admin.register(Fonctionnalite)
class FonctionnaliteAdmin(admin.ModelAdmin):
    list_display = ('code', 'nom', 'description')

@admin.register(Utilisateur)
class UtilisateurAdmin(admin.ModelAdmin):
    list_display = ('email', 'nom', 'prenom', 'role', 'is_active')
    list_filter = ('role', 'is_active')
    search_fields = ('email', 'nom', 'prenom')
    filter_horizontal = ('fonctionnalites', 'groups', 'user_permissions')
