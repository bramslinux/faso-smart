from django.db import models
from django.utils import timezone
from datetime import timedelta
import random
import string
class Etablissement(models.Model):
    nom = models.CharField(max_length=100)
    code_etablissement = models.CharField(max_length=20, unique=True)
    adresse = models.CharField(max_length=255)
    telephone = models.CharField(max_length=20, blank=True, null=True)
    type = models.CharField(max_length=50, choices=[('public', 'Public'), ('prive', 'Privé')])
    logo = models.ImageField(upload_to="logos/", blank=True, null=True)
    ville = models.CharField(max_length=100)
    longitude = models.IntegerField(default=0)
    latitude = models.IntegerField(default=0)

    # Relation ManyToMany avec Enseignant via ProfilEnseignant dans utilisateurs
    enseignants = models.ManyToManyField(
        'utilisateurs.Enseignant',
        through='utilisateurs.ProfilEnseignant',
        related_name='etablissements'
    )

    def __str__(self):
        return f"{self.code_etablissement} - {self.ville}"


class Classe(models.Model):
    niveau = models.CharField(max_length=100)
    etablissement = models.ForeignKey(
        Etablissement,
        on_delete=models.CASCADE,
        related_name="classes"
    )

    # Relation ManyToMany vers Eleve via Demande dans l'app scolarite
    eleves = models.ManyToManyField(
        'utilisateurs.Eleve',
        through='scolarite.Demande',
        related_name='classes'
    )

    def __str__(self):
        return f"Classe {self.niveau}"


class Salle(models.Model):
    nom = models.CharField(max_length=50)
    capacite = models.PositiveIntegerField(default=0)
    type_salle = models.CharField(max_length=50, blank=True)
    #code_salle =models.CharField(unique=True,max_length=50,null=True, blank=True)
    classe = models.ForeignKey(
        "Classe",
        on_delete=models.CASCADE,
        related_name="salle"
    )

    # Relation ManyToMany vers Eleve via Inscription dans l'app scolarite
    eleve = models.ManyToManyField(
        'utilisateurs.Eleve',
        through='scolarite.Inscription',
        related_name='salles_inscription'
    )

    def __str__(self):
        return f"{self.nom} ({self.type_salle})"


class Periode(models.Model):
    annee_scolaire = models.CharField(max_length=200)
    debut = models.DateField()
    fin = models.DateField()
    etablissement = models.ForeignKey(
        Etablissement,
        on_delete=models.CASCADE,
        related_name='periodes'
    )

    def __str__(self):
  
        return f"{self.annee_scolaire} - {self.etablissement}"
 

#---------souscription------------------#

class SouscriptionEtablissement(models.Model):
    """
    Modèle représentant une souscription d'établissement à SchoolApp.
    Le code de souscription est généré immédiatement mais activé après paiement confirmé.
    """

    # --- Statuts possibles ---
    STATUT_CHOICES = [
        ('pending', 'En attente de paiement'),
        ('completed', 'Payé et actif'),
        ('cancelled', 'Paiement annulé'),
        ('expired', 'Expiré'),
    ]

    # --- Champs principaux ---
    code_souscription = models.CharField(
        max_length=8,
        unique=True,
        blank=True,
        null=True,
        help_text="Code unique généré dès l'initiation du paiement."
    )
    montant = models.PositiveIntegerField(
        default=0, 
        help_text="Montant de la souscription en FCFA."
    )
    date_souscription = models.DateTimeField(
        blank=True,
        null=True,
        help_text="Date à laquelle la souscription a été payée et activée."
    )
    expires_at = models.DateTimeField(
        blank=True,
        null=True,
        help_text="Date d'expiration de la souscription."
    )

    # --- Relations ---
    chef = models.ForeignKey(
        'utilisateurs.ChefEtablissement',
        on_delete=models.CASCADE,
        related_name='souscriptions'
    )
    etablissement = models.ForeignKey(
        'Etablissement',
        on_delete=models.CASCADE,
        related_name='souscriptions'
    )

    # --- Données de paiement ---
    invoice_token = models.CharField(
        max_length=255,
        blank=True,
        null=True,
        help_text="Token de la facture PayDunya."
    )
    paye = models.BooleanField(
        default=False, 
        help_text="Indique si la souscription a été payée."
    )
    
    # 🆕 Nouveau champ pour traçabilité
    statut = models.CharField(
        max_length=20,
        choices=STATUT_CHOICES,
        default='pending',
        help_text="Statut actuel de la souscription."
    )
    
    # 🆕 Horodatage
    created_at = models.DateTimeField(
        auto_now_add=True,
        help_text="Date de création de la souscription."
    )
    updated_at = models.DateTimeField(
        auto_now=True,
        help_text="Dernière mise à jour."
    )

    class Meta:
        verbose_name = "Souscription Établissement"
        verbose_name_plural = "Souscriptions Établissements"
        ordering = ['-date_souscription', '-created_at']
        indexes = [
            models.Index(fields=['code_souscription']),
            models.Index(fields=['invoice_token']),
            models.Index(fields=['statut', 'paye']),
        ]

    # ========================
    #   MÉTHODES MÉTIERS
    # ========================
 

    def __str__(self):
        statut_display = self.get_statut_display()
        code = self.code_souscription or "Non généré"
        return f"{self.etablissement.nom} - {code} ({statut_display})"

    # --- Génération de code unique ---
    def generer_code_unique(self):
        """
        Génère un code aléatoire unique de 8 caractères alphanumériques.
        Format: XXXX-XXXX pour meilleure lisibilité.
        """
        while True:
            # Génère 8 caractères
            code = ''.join(random.choices(string.ascii_uppercase + string.digits, k=8))
            
            # Vérifie l'unicité
            if not SouscriptionEtablissement.objects.filter(code_souscription=code).exists():
                return code

    # --- Activation après paiement ---
    def activer_apres_paiement(self, duree_jours=365):
        """
        Active la souscription après un paiement réussi confirmé par PayDunya.
        - Génère le code si pas déjà fait
        - Met à jour la date de souscription
        - Définit la date d'expiration
        - Marque comme payée
        - Change le statut en 'completed'
        """
        # Générer le code si pas encore fait
        if not self.code_souscription:
            self.code_souscription = self.generer_code_unique()
        
        # Activer la souscription
        self.paye = True
        self.statut = 'completed'
        self.date_souscription = timezone.now()
        self.expires_at = timezone.now() + timedelta(days=duree_jours)
        
        self.save(update_fields=[
            'paye', 
            'statut',
            'code_souscription', 
            'date_souscription', 
            'expires_at'
        ])
        
        print(f"✅ Souscription activée: {self.code_souscription}")

    # --- Vérifie si la souscription est expirée ---
    def est_expiree(self):
        """Retourne True si la souscription est expirée, False sinon."""
        if not self.expires_at:
            return False
        
        is_expired = timezone.now() > self.expires_at
        
        # Mettre à jour le statut si expiré
        if is_expired and self.statut == 'completed':
            self.statut = 'expired'
            self.save(update_fields=['statut'])
        
        return is_expired

    # --- Vérifie si le code est utilisable ---
    def est_valide(self):
        """
        Retourne True si la souscription est payée, complétée et non expirée.
        C'est la méthode à utiliser pour vérifier l'accès à l'application.
        """
        return (
            self.paye and 
            self.statut == 'completed' and 
            not self.est_expiree()
        )

    # --- Statut lisible (pour compatibilité) ---
    def get_statut_lisible(self):
        """Retourne une chaîne de statut lisible (méthode héritée)."""
        if self.statut == 'pending':
            return "En attente de paiement"
        elif self.statut == 'cancelled':
            return "Paiement annulé"
        elif self.statut == 'expired' or self.est_expiree():
            return "Expirée"
        elif self.statut == 'completed':
            return "Active"
        return "Statut inconnu"

    # --- Annuler la souscription ---
    def annuler(self):
        """Annule la souscription (appelé si paiement annulé)."""
        self.statut = 'cancelled'
        self.save(update_fields=['statut'])

    # --- Jours restants ---
    def jours_restants(self):
        """Retourne le nombre de jours restants avant expiration."""
        if not self.expires_at or self.est_expiree():
            return 0
        delta = self.expires_at - timezone.now()
        return max(0, delta.days)

    # --- Informations détaillées ---
    def get_info_complete(self):
        """Retourne un dictionnaire avec toutes les informations de la souscription."""
        return {
            'id': self.id,
            'code': self.code_souscription,
            'montant': self.montant,
            'statut': self.statut,
            'statut_lisible': self.get_statut_lisible(),
            'paye': self.paye,
            'est_valide': self.est_valide(),
            'est_expiree': self.est_expiree(),
            'jours_restants': self.jours_restants(),
            'date_souscription': self.date_souscription,
            'expires_at': self.expires_at,
            'etablissement': {
                'id': self.etablissement.id,
                'nom': self.etablissement.nom,
                'code': self.etablissement.code_etablissement
            },
            'chef': {
                'id': self.chef.id,
                'email': self.chef.email,
                'nom': getattr(self.chef, 'nom', '')
            }
        }