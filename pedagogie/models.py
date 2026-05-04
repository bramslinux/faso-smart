from django.db import models

class Trimestre(models.Model):
    nom = models.CharField(max_length=50)
    date_debut = models.DateField()
    date_fin = models.DateField()
    periode = models.ForeignKey(
        'administration.Periode', on_delete=models.CASCADE, related_name='trimestres'
    )

    def __str__(self):
        return f"{self.nom} - {self.periode}"


class Seance(models.Model):
   
    enseignant = models.ForeignKey(
        'utilisateurs.ProfilEnseignant', on_delete=models.CASCADE, related_name="seances"
    )
    cours = models.ForeignKey(
        'scolarite.Cours', on_delete=models.CASCADE, related_name="seances"
    )
    salle = models.ForeignKey(
        'administration.Salle', on_delete=models.CASCADE, related_name="seances"
    )
    periode = models.ForeignKey(
        'administration.Periode', on_delete=models.CASCADE, related_name="seances"
    )

    # Relation ManyToMany vers Eleve via Absence
   
    
   

    jours = models.CharField(
        max_length=10,
        choices=[
            ('Lundi', 'Lundi'), ('Mardi', 'Mardi'), ('Mercredi', 'Mercredi'),
            ('Jeudi', 'Jeudi'), ('Vendredi', 'Vendredi'),
            ('Samedi', 'Samedi'), ('Dimanche', 'Dimanche')
        ]
    )
    heure_debut = models.TimeField()
    heure_fin = models.TimeField()
    

    

    class Meta:
        # Suppression du champ annee_scolaire car il n'existe pas ici
        unique_together = ('enseignant', 'cours', 'salle', 'jours', 'heure_debut')

    def __str__(self):
        return f"Seance {self.cours.libelle} - {self.jours} {self.heure_debut}"


class Absence(models.Model):
    motif = models.CharField(max_length=200)
    justifier = models.BooleanField(default=False)
    seance = models.ForeignKey(
        Seance, on_delete=models.CASCADE, related_name='absences'
    )
    inscription = models.ForeignKey(
        'scolarite.Inscription', on_delete=models.CASCADE, related_name='absences'
    )

    def __str__(self):
        return f"Absence de {self.eleve} pour {self.seance}"


class Pourcentage(models.Model):
    valeur = models.FloatField(help_text="Valeur du pourcentage (ex: 30 pour 30%)")
    etablissement = models.ForeignKey('administration.Etablissement', on_delete=models.CASCADE, related_name='notes')

    def __str__(self):
        return f"{self.valeur} %"


class Devoir(models.Model):
    titre = models.CharField(max_length=100)
    cours = models.ForeignKey('scolarite.Cours', on_delete=models.CASCADE, related_name='devoirs')
    pourcentage = models.ForeignKey(Pourcentage, on_delete=models.CASCADE, related_name='devoirs')
    date_devoir = models.DateField()
    type = models.CharField(max_length=50)  # "Exercice", "Contrôle", etc.
    note_max = models.FloatField(default=20)
    trimestre = models.ForeignKey(Trimestre, on_delete=models.CASCADE, related_name='devoirs')
    salle = models.ForeignKey('administration.Salle', on_delete=models.CASCADE, related_name='devoirs')

    def __str__(self):
        return f"{self.titre} ({self.cours.libelle}) - {self.pourcentage.valeur}%"


class Note(models.Model):
    devoir = models.ForeignKey(Devoir, on_delete=models.CASCADE, related_name='notes')
    inscription = models.ForeignKey('scolarite.Inscription', on_delete=models.CASCADE, related_name='notes')
    valeur = models.FloatField(null=True, blank=True)
    remarque = models.TextField(blank=True)
    bareme = models.FloatField(default=20)


    def __str__(self):
        return f"{self.eleve} - {self.devoir} ({self.trimestre.nom}) : {self.valeur}/{self.bareme}"
