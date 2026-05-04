from django.db import models
from smart_selects.db_fields import ChainedForeignKey
 # Assurez-vous que le modèle Eleve est bien là
# from utilisateurs.models import AncienEleve  # Si vous utilisez ce modèle plus tard

class Cours(models.Model):
    libelle = models.CharField(max_length=100)
    volume_horaire = models.PositiveIntegerField(default=0)
    classes = models.ManyToManyField('administration.Classe', through='Coefficient', related_name='cours')
    etablissement  = models.ForeignKey('administration.Etablissement', on_delete=models.CASCADE,related_name='cours')
   

    def __str__(self):
        return self.libelle


class Coefficient(models.Model):
    classe = models.ForeignKey('administration.Classe', on_delete=models.CASCADE)
    cours = models.ForeignKey(Cours, on_delete=models.CASCADE)
    valeur = models.FloatField()

    class Meta:
        unique_together = (('classe', 'cours'),)

    def __str__(self):
        return f"{self.classe} - {self.cours} : {self.valeur}"


class Demande(models.Model):
    eleve = models.ForeignKey('utilisateurs.Eleve',
        on_delete=models.CASCADE,
        related_name="demandes"
    )
    niveau = models.ForeignKey(
        'administration.Classe',
        on_delete=models.CASCADE,
        related_name="demandes"
    )

    bulletin = models.FileField(
        upload_to="demandes/bulletins/",
        blank=True
    )
    dernier_diplome = models.FileField(
        upload_to="demandes/diplomes/",
        null=True,
        blank=True
    )
    photo = models.ImageField(
        upload_to="demandes/diplomes/",
        null=True,
        blank=True
    )

    date_demande = models.DateField(auto_now_add=True)

    statut = models.CharField(
        max_length=20,
        choices=[
            ("en_attente", "En attente"),
            ("acceptee", "Acceptée"),
            ("refusee", "Refusée"),
        ],
        default="en_attente"
    )

    def __str__(self):
        return f"Demande de {self.eleve} pour {self.niveau} [{self.statut}]"

class planPaiment(models.Model):
    libele = models.CharField(max_length=50)
    classe = models.ForeignKey(
        'administration.Classe', on_delete=models.CASCADE, related_name="planPaiment"
    )

class Inscription(models.Model):
    eleve = models.ForeignKey('utilisateurs.Eleve', on_delete=models.CASCADE, related_name="inscriptions")
    salle = models.ForeignKey('administration.Salle', on_delete=models.CASCADE, related_name="inscriptions")
    periode = models.ForeignKey('administration.Periode', on_delete=models.CASCADE, related_name="inscriptions")
   
    matricule = models.CharField(max_length=50)
    date_inscription = models.DateField(auto_now_add=True)
    statut = models.CharField(
        max_length=20,
        choices=[('en_attente', 'En attente'), ('validee', 'Validée'), ('refusee', 'Refusée')],
        default='validee'
    )

    Inscription = models.ManyToManyField(
        'pedagogie.Seance', through='pedagogie.Absence', related_name='inscription'
    )


    devoir = models.ManyToManyField(
        
        'pedagogie.Devoir', through='pedagogie.Note', related_name='inscription'
    )
    plan = models.ForeignKey(
        planPaiment, on_delete=models.CASCADE, related_name="inscription"
    )

    frais = models.ManyToManyField(
        
        'fraisScoalaire', through='paiement', related_name='frais'
    )

    def __str__(self):
        return f"Inscription de {self.eleve} en {self.salle} ({self.periode})"





class echeance(models.Model):
    libele = libele = models.CharField(max_length=50)
    plan = models.ForeignKey(
        planPaiment, on_delete=models.CASCADE, related_name="echeance"
    )
    montant = models.DecimalField(max_digits=10, decimal_places=2)

class Tranche(models.Model):
    date_paiement = models.DateField()
    status = models.CharField(max_length=50)
    inscription = models.ForeignKey(Inscription, on_delete=models.CASCADE, related_name='tranches')
    montant = models.DecimalField(max_digits=10, decimal_places=2)
    echeance = models.ForeignKey(
        echeance, on_delete=models.CASCADE, related_name='echeance'
    )
    def __str__(self):
        return f"Tranche de {self.montant} - {self.inscription}"
    
class fraisScoalaire(models.Model):
    libele = libele = libele = models.CharField(max_length=50)
    montant = models.DecimalField(max_digits=10, decimal_places=2)
    etablissement  = models.ForeignKey('administration.Etablissement', on_delete=models.CASCADE,related_name='frais')

class paiement(models.Model):
    inscription = models.ForeignKey(
        Inscription, on_delete=models.CASCADE, related_name='paiement'
    )

    frais= models.ForeignKey(
        fraisScoalaire, on_delete=models.CASCADE, related_name='paiement'
    )
    montant = models.DecimalField(max_digits=10, decimal_places=2)