from rest_framework import serializers
from .models import Cours, Coefficient, Demande, Inscription, Tranche ,paiement,planPaiment,echeance,fraisScoalaire
from administration.models import Classe, Etablissement, Periode,Salle
from utilisateurs.models import Eleve,Enseignant# Import Eleve model
from administration.models import Etablissement, Periode # Import Etablissement and Periode
from utilisateurs.serializers import EleveSerializer# Import from utilisateurs app
from pedagogie.models import Seance


class EtablissementSerializer(serializers.ModelSerializer):
    class Meta:
        model = Etablissement
        fields = '__all__'


class PeriodeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Periode
        fields = '__all__'

class ClasseSerializer(serializers.ModelSerializer):
    class Meta:
        model = Classe
        fields = '__all__'


class CoursSerializer(serializers.ModelSerializer):
    etablissement = EtablissementSerializer(read_only=True)
    class Meta:
        model = Cours
        fields = ['id', 'libelle', 'volume_horaire', 'etablissement']



class CoefficientSerializer(serializers.ModelSerializer):
    class Meta:
        model = Coefficient
        fields = '__all__'



""""

class DemandeSerializer(serializers.ModelSerializer):
    # Affiche le nom de l'élève et du niveau (classe)
    eleve_nom = serializers.StringRelatedField(source="eleve", read_only=True)
    niveau_nom = serializers.StringRelatedField(source="classe", read_only=True)
    niveau_id = serializers.StringRelatedField(source="classe", read_only=True)
    etablissement_nom = serializers.SerializerMethodField()
    etablissement_id = serializers.SerializerMethodField()
    etablissement = serializers.PrimaryKeyRelatedField(
        queryset=Etablissement.objects.all(), write_only=True
    )
    # Liste des classes disponibles dans le même établissement
    classes_disponibles = serializers.SerializerMethodField()

    # Fichiers facultatifs
    bulletin = serializers.FileField(required=False, allow_null=True)
    dernier_diplome = serializers.FileField(required=False, allow_null=True)
    photo = serializers.ImageField(required=False, allow_null=True)

    class Meta:
        model = Demande
        fields = '__all__'
        read_only_fields = ('statut', 'eleve')  # Ces champs sont définis automatiquement


    def get_etablissement_nom(self, obj):
        if obj.niveau and obj.niveau.etablissement:
            return obj.niveau.etablissement.nom
        return None
    
    def get_etablissement_id(self, obj):
        if obj.niveau and obj.niveau.etablissement:
            return obj.niveau.etablissement.id
        return None
    
    def get_niveau_id(self, obj):
        return obj.niveau.id if obj.niveau else None
       
    
    def get_classes_disponibles(self, obj):
        
        #Retourne toutes les classes (niveaux) appartenant à l'établissement choisi.
        
        etablissement = getattr(obj, 'etablissement', None)
        if not etablissement:
            return []

        classes = Classe.objects.filter(etablissement=etablissement).distinct()
        return [{"id": c.id, "nom": str(c)} for c in classes]

    def validate(self, attrs):
        
        #Empêche un élève de faire plusieurs demandes pour le même niveau.
        
        request = self.context.get('request')
        if not request or not hasattr(request, 'user'):
            raise serializers.ValidationError("Utilisateur manquant.")

        # Récupère l'élève connecté
        try:
            eleve_instance = Eleve.objects.get(pk=request.user.pk)
        except Eleve.DoesNotExist:
            raise serializers.ValidationError("Seuls les élèves peuvent soumettre une demande.")

 # Vérifie que l'élève n'a pas déjà fait une demande pour cette classe
        classe = attrs.get("classe")
        if classe and Demande.objects.filter(eleve=eleve_instance, classe=classe).exists():
            raise serializers.ValidationError("Vous avez déjà fait une demande pour ce niveau.")

        return attrs

    def create(self, validated_data):
        
        #Crée une demande en associant automatiquement l'élève connecté.
        
        request = self.context.get('request')
        user = request.user

        try:
            eleve_instance = Eleve.objects.get(pk=request.user.pk)
        except Eleve.DoesNotExist:
            raise serializers.ValidationError("Seuls les élèves peuvent soumettre une demande.")

        validated_data.pop('etablissement', None)
        # Création de la demande avec l'élève associé
        demande = Demande.objects.create(
            eleve=eleve_instance,
            **validated_data
        )
        return demande

    
"""
class DemandeSerializer(serializers.ModelSerializer):
    # Affiche le nom de l'élève et du niveau (classe)
    eleve_nom = serializers.StringRelatedField(source="eleve", read_only=True)
    niveau_nom = serializers.CharField(source="niveau.niveau", read_only=True)
    niveau_id = serializers.StringRelatedField(source="classe", read_only=True)
    etablissement_nom = serializers.SerializerMethodField()
    etablissement_id = serializers.SerializerMethodField()
    etablissement = serializers.PrimaryKeyRelatedField(
        queryset=Etablissement.objects.all(), write_only=True
    )
    # Liste des classes disponibles dans le même établissement
    classes_disponibles = serializers.SerializerMethodField()

    class Meta:
        model = Demande
        fields = '__all__'
        read_only_fields = ('statut', 'eleve')

    # ✨ SOLUTION: Override to_representation pour modifier l'affichage sans toucher aux champs
    def to_representation(self, instance):
        """
        Personnalise la représentation pour afficher les URLs complètes des fichiers
        """
        representation = super().to_representation(instance)
        request = self.context.get('request')
        
        if request:
            # Convertir les chemins de fichiers en URLs complètes
            if instance.bulletin:
                try:
                    representation['bulletin'] = request.build_absolute_uri(instance.bulletin.url)
                except Exception:
                    representation['bulletin'] = None
            
            if instance.dernier_diplome:
                try:
                    representation['dernier_diplome'] = request.build_absolute_uri(instance.dernier_diplome.url)
                except Exception:
                    representation['dernier_diplome'] = None
            
            if instance.photo:
                try:
                    representation['photo'] = request.build_absolute_uri(instance.photo.url)
                except Exception:
                    representation['photo'] = None
        
        return representation

    def get_etablissement_nom(self, obj):
        if obj.niveau and obj.niveau.etablissement:
            return obj.niveau.etablissement.nom
        return None
    
    def get_etablissement_id(self, obj):
        if obj.niveau and obj.niveau.etablissement:
            return obj.niveau.etablissement.id
        return None
    
    def get_niveau_id(self, obj):
        return obj.niveau.id if obj.niveau else None
       
    def get_classes_disponibles(self, obj):
        """
        Retourne toutes les classes (niveaux) appartenant à l'établissement choisi.
        """
        etablissement = getattr(obj, 'etablissement', None)
        if not etablissement:
            return []

        classes = Classe.objects.filter(etablissement=etablissement).distinct()
        return [{"id": c.id, "nom": str(c)} for c in classes.niveau]

    def validate(self, attrs):
        """
        Empêche un élève de faire plusieurs demandes pour le même niveau.
        """
        request = self.context.get('request')
        if not request or not hasattr(request, 'user'):
            raise serializers.ValidationError("Utilisateur manquant.")

        # Récupère l'élève connecté
        try:
            eleve_instance = Eleve.objects.get(pk=request.user.pk)
        except Eleve.DoesNotExist:
            raise serializers.ValidationError("Seuls les élèves peuvent soumettre une demande.")

        # Vérifie que l'élève n'a pas déjà fait une demande pour cette classe
        classe = attrs.get("classe")
        if classe and Demande.objects.filter(eleve=eleve_instance, classe=classe).exists():
            raise serializers.ValidationError("Vous avez déjà fait une demande pour ce niveau.")

        return attrs

    def create(self, validated_data):
        """
        Crée une demande en associant automatiquement l'élève connecté.
        """
        request = self.context.get('request')
        
        try:
            eleve_instance = Eleve.objects.get(pk=request.user.pk)
        except Eleve.DoesNotExist:
            raise serializers.ValidationError("Seuls les élèves peuvent soumettre une demande.")

        validated_data.pop('etablissement', None)
        
        # Création de la demande avec l'élève associé
        demande = Demande.objects.create(
            eleve=eleve_instance,
            **validated_data
        )
        return demande

class InscriptionSerializer(serializers.ModelSerializer):
    etablissement = serializers.IntegerField(write_only=True)
    niveau = serializers.CharField(write_only=True)
    eleve_details = serializers.SerializerMethodField()

    eleve_nom = serializers.CharField(source='eleve.nom', read_only=True)
    eleve_prenom = serializers.CharField(source='eleve.prenom', read_only=True)
    
    class Meta:
        model = Inscription
      
        fields = ['id', 'eleve', 'eleve_nom', 'eleve_prenom', 'eleve_id', 
                  'matricule', 'date_inscription', 'statut', 'salle', 'periode', 
                  'plan', 'etablissement', 'niveau','eleve_details']
        read_only_fields = ['matricule', 'date_inscription', 'statut', 'salle','periode']

    def create(self, validated_data):
        eleve = validated_data.get('eleve')
        plan = validated_data.get('plan')
       
        etablissement = self.context['request'].data.get('etablissement')
        niveau = self.context['request'].data.get('niveau')
        

        periode = Periode.objects.filter(etablissement_id=etablissement).first()
        if not periode:
            raise serializers.ValidationError("Aucune période active n'est définie.")
        

        if Inscription.objects.filter(eleve=eleve,periode=periode).exists():
            raise serializers.ValidationError("Cet élève a déjà une inscription.")


        # On cherche la classe correspondan  
        classe = Classe.objects.filter(etablissement_id=etablissement, id=niveau).first()
        if not classe:
                raise serializers.ValidationError("Aucune classe trouvée pour ce niveau dans cet établissement.")

            
            # On cherche une salle de cette classe avec capacité disponible
        salle_disponible = None
        for salle in classe.salle.all():
                nb_inscrits = salle.inscriptions.count()
                if nb_inscrits < salle.capacite:
                    salle_disponible = salle
                    break

        if not salle_disponible:
                raise serializers.ValidationError("Aucune salle disponible pour ce niveau (toutes les salles sont pleines).")


            # Création de l'inscription

        inscription = Inscription.objects.create(
                eleve=eleve,
                salle=salle_disponible,
                periode=periode,
                plan=plan
            )

        # Génération automatique du matricule
        inscription.matricule = f"MAT-{inscription.id:05d}"
        inscription.save()

        return inscription

    def get_eleve_details(self, obj):
        if obj.eleve:
            return {
                'id': obj.eleve.id,
                'nom': obj.eleve.nom,
                'prenom': obj.eleve.prenom,
            }
        return None

class TrancheSerializer(serializers.ModelSerializer):
    inscription = InscriptionSerializer(read_only=True)
    inscription_id = serializers.PrimaryKeyRelatedField(queryset=Inscription.objects.all(), source='inscription', write_only=True)

    class Meta:
        model = Tranche
        fields = '__all__'


class EnseignantSerializer(serializers.ModelSerializer):
    class Meta:
        model = Enseignant
        fields = '__all__'


class SeanceSerializer(serializers.ModelSerializer):
    class Meta:
        model = Seance
        fields = '__all__'
        


class echeanceSerializer(serializers.ModelSerializer):
    class Meta : 
        model = echeance
        fields = '__all__'


class fraisSerializer(serializers.ModelSerializer):
    class Meta : 
        model = fraisScoalaire
        fields = '__all__'


class paiementSerializer(serializers.ModelSerializer):
    class Meta: 
        model = paiement
        fields = '__all__'


class planSerializer(serializers.ModelSerializer):
    class Meta: 
        model = planPaiment
        fields = '__all__'