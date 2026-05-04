# pedagogie/serializers.py
from rest_framework import serializers
from .models import Note, Devoir, Absence, Trimestre, Seance, Pourcentage
from administration.models import Etablissement,Salle
from administration.serializers import PeriodeSerializer
from scolarite.serializers import CoursSerializer
from administration.models import Periode
from utilisateurs.models import ProfilEnseignant
from scolarite.models import Cours
# ---------------------------
# Note
# ---------------------------
class NoteSerializer(serializers.ModelSerializer):
    class Meta:
        model = Note
        fields = '__all__'


# ---------------------------
# Devoir
# ---------------------------
class DevoirSerializer(serializers.ModelSerializer):
    # On inclut aussi le pourcentage (relation ForeignKey)
    #salle = serializers.PrimaryKeyRelatedField(queryset=Salle.objects.all())
    pourcentage = serializers.PrimaryKeyRelatedField(queryset=Pourcentage.objects.all())
    class Meta:
        model = Devoir
        fields = '__all__'


# ---------------------------
# Absence
# ---------------------------
class AbsenceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Absence
        fields = '__all__'


# ---------------------------
# Trimestre
# ---------------------------
class TrimestreSerializer(serializers.ModelSerializer):
    class Meta:
        model = Trimestre
        fields = ['id', 'nom', 'date_debut', 'date_fin', 'periode']

    def validate(self, data):
        """
        Validation pour s'assurer que la date de début < date de fin
        """
        if data['date_debut'] > data['date_fin']:
            raise serializers.ValidationError("La date de début doit être avant la date de fin.")
        return data


# ---------------------------
# Seance
class SeanceSerializer(serializers.ModelSerializer):
    cours_libelle = serializers.CharField(source='cours.libelle', read_only=True)
    enseignant_nom = serializers.SerializerMethodField()
    salle_nom = serializers.CharField(source='salle.nom', read_only=True)

    periode = serializers.PrimaryKeyRelatedField(queryset=Periode.objects.all())
    cours = serializers.PrimaryKeyRelatedField(queryset=Cours.objects.all())
    enseignant = serializers.PrimaryKeyRelatedField(queryset=ProfilEnseignant.objects.all())
    salle = serializers.PrimaryKeyRelatedField(queryset=Salle.objects.all())

    class Meta:
        model = Seance
        fields = '__all__'

    def get_cours_libelle(self, obj):
        return obj.cours.libelle if obj.cours else None

    def get_enseignant_nom(self, obj):
        if obj.enseignant and obj.enseignant.enseignant:
            enseignant_obj = obj.enseignant.enseignant
            return f"{enseignant_obj.prenom} {enseignant_obj.nom}"
        return None

# ---------------------------
# Pourcentage
# ---------------------------
class PourcentageSerializer(serializers.ModelSerializer):
    etablissement = serializers.PrimaryKeyRelatedField(queryset=Etablissement.objects.all())
    class Meta:
        model = Pourcentage
        fields = '__all__'
