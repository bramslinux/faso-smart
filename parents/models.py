from django.db import models

# Create your models here.
# parents/models.py
from django.db import models


class SouscriptionParent(models.Model):
    montant = models.PositiveIntegerField(default=0)
    date_souscription = models.DateField()
    parent = models.ForeignKey('utilisateurs.Parent', on_delete=models.CASCADE, related_name='souscriptions')
    eleve = models.ForeignKey('utilisateurs.Eleve', on_delete=models.CASCADE, related_name='souscriptions')

    def __str__(self):
        return f"Souscription {self.parent} par {self.chef} ({self.date_souscription})"
