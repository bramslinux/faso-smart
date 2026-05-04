from rest_framework import serializers
from .models import Etablissement, Periode , Salle, Classe ,SouscriptionEtablissement
from django.utils import timezone
from utilisateurs.serializers import EleveSerializer
from scolarite.models import Inscription
from scolarite.serializers import InscriptionSerializer
import uuid
class EtablissementSerializer(serializers.ModelSerializer):
    class Meta:
        model = Etablissement
        exclude = ['longitude','latitude']
        read_only_fields = ['code_etablissement']  # Le code est généré automatiquement

    def create(self, validated_data):
        # Génération automatique du code
        code = f"ETAB-{uuid.uuid4().hex[:6].upper()}"
        validated_data['code_etablissement'] = code
        
        # Création de l'établissement
        etablissement = Etablissement.objects.create(**validated_data)
        return etablissement

class PeriodeSerializer(serializers.ModelSerializer):
    etablissement = EtablissementSerializer(read_only=True)
    etablissement_id = serializers.PrimaryKeyRelatedField(queryset=Etablissement.objects.all(), source='etablissement', write_only=True)

    class Meta:
        model = Periode
        fields = '__all__'

class ClasseSerializer(serializers.ModelSerializer):
    etablissement = serializers.StringRelatedField(read_only=True)
    class Meta:
        model = Classe
        fields = '__all__'



class SalleSerializer(serializers.ModelSerializer):
    class Meta:
        model = Salle
        fields = ['id', 'nom', 'capacite', 'type_salle', 'classe']

class SalleListSerializer(serializers.ModelSerializer):
    classe_id = serializers.IntegerField(source='classe.id', read_only=True)
    classe_nom = serializers.CharField(source='classe.nom', read_only=True)
    niveau = serializers.CharField(source='classe.niveau', read_only=True)
    matricules = serializers.SerializerMethodField()  # Utilisation de SerializerMethodField pour récupérer les matricules
    inscription = serializers.SerializerMethodField() 
    eleve = EleveSerializer(many=True, read_only=True)
   

    class Meta:
        model = Salle
        fields = ['id', 'nom', 'capacite', 'type_salle', 'classe_id', 'classe_nom', 'niveau', 'eleve', 'matricules','inscription']

    def get_matricules(self, obj):
        # Récupération des matricules des inscriptions associées à la salle
        matricules = Inscription.objects.filter(salle=obj).values_list('matricule', flat=True)
        return list(matricules)  # Convertir en liste pour le serializer

    def get_inscription(self, obj):
        # Récupération des matricules des inscriptions associées à la salle
        inscription = Inscription.objects.filter(salle=obj).values_list('id', flat=True)
        return list(inscription) 
class SouscriptionEtablissementSerializer(serializers.ModelSerializer):
    code_souscription = serializers.CharField(read_only=True)
    est_expiree = serializers.SerializerMethodField()
    est_active = serializers.SerializerMethodField()
    class Meta:
        model = SouscriptionEtablissement
        fields = ['id', 'code_souscription', 'montant', 'date_souscription', 
                  'expires_at', 'chef', 'etablissement', 'paye', 
                  'est_expiree', 'est_active', 'invoice_token']

    def get_est_expiree(self, obj):
        return obj.est_expiree()
    
    def get_est_active(self, obj):
        return obj.paye and not obj.est_expiree()