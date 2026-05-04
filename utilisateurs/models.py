from django.db import models
from django.contrib.auth.models import AbstractBaseUser, BaseUserManager, Group, Permission
from django.utils import timezone
from django.db.models.signals import post_save
from django.dispatch import receiver

# Dictionnaire des fonctionnalités par rôle
ROLE_FONCTIONNALITES = {
    "censeur": ["view_students", "view_absences", "view_exams", "view_sessions"],
    "enseignant": ["view_students", "add_grades", "view_sessions"],
    "caissier": ["manage_payments", "view_finances"],
    "chef": ["manage_users", "view_reports", "view_statistics"],
    "administrateur": ["all"],
}

# ---------------------
# Gestion des utilisateurs
# ---------------------
class UtilisateurManager(BaseUserManager):
    use_in_migrations = True

    def _create_user(self, email, password, **extra_fields):
        if not email:
            raise ValueError("L'email doit être fourni")
        email = self.normalize_email(email)
        user = self.model(email=email, **extra_fields)
        user.set_password(password)
        user.save(using=self._db)
        return user

    def create_user(self, email, password=None, **extra_fields):
        extra_fields.setdefault('is_staff', False)
        extra_fields.setdefault('is_superuser', False)
        return self._create_user(email, password, **extra_fields)

    def create_superuser(self, email, password=None, **extra_fields):
        extra_fields.setdefault('is_staff', True)
        extra_fields.setdefault('is_superuser', True)
        return self._create_user(email, password, **extra_fields)

# ---------------------
# Modèles
# ---------------------
class Fonctionnalite(models.Model):
    code = models.CharField(max_length=100, unique=True)
    nom = models.CharField(max_length=150)
    description = models.TextField(blank=True)

    def __str__(self):
        return self.nom


class Utilisateur(AbstractBaseUser):
    GENRE_CHOICES = [('M', 'Masculin'), ('F', 'Féminin')]
    ROLE_CHOICES = [
        ('parent', 'Parent'),
        ('eleve', 'Élève'),
        ('enseignant', 'Enseignant'),
        ('chef', 'Chef d’établissement'),
        ('censeur', 'Censeur'),
        ('caissier', 'Caissier'),
        ('administrateur', 'Administrateur'),
    ]

    nom = models.CharField(max_length=100)
    prenom = models.CharField(max_length=100)
    email = models.EmailField(unique=True)
    telephone = models.CharField(max_length=20, blank=True)
    role = models.CharField(max_length=20, choices=ROLE_CHOICES)
    date_creation = models.DateTimeField(default=timezone.now)
    statut = models.BooleanField(default=True)
    date_naissance = models.DateField(null=True, blank=True)
    genre = models.CharField(max_length=1, choices=GENRE_CHOICES, blank=True, null=True)
    groups = models.ManyToManyField(Group, related_name='customuser_set', blank=True)
    user_permissions = models.ManyToManyField(Permission, related_name='customuser_set', blank=True)

    fonctionnalites = models.ManyToManyField('Fonctionnalite', blank=True, related_name='utilisateurs')
    
    is_active = models.BooleanField(default=True)
    is_staff = models.BooleanField(default=False)
    is_superuser = models.BooleanField(default=False)

    objects = UtilisateurManager()

    USERNAME_FIELD = 'email'
    REQUIRED_FIELDS = ['nom', 'prenom']

    def __str__(self):
        return f"{self.prenom} {self.nom}"


# ---------------------
# Signal pour lier automatiquement les fonctionnalités
# ---------------------
@receiver(post_save, sender=Utilisateur)
def assign_fonctionnalites_par_role(sender, instance, created, **kwargs):
    if created:
        codes = ROLE_FONCTIONNALITES.get(instance.role, [])
        for code in codes:
            # récupérer ou créer la fonctionnalité
            fonctionnalite, _ = Fonctionnalite.objects.get_or_create(
                code=code,
                defaults={'nom': code.capitalize()}
            )
            instance.fonctionnalites.add(fonctionnalite)

# ---------------------
# Héritage par rôle spécifique
# ---------------------
class ChefEtablissement(Utilisateur):
    date_embauche = models.DateField()
    etablissement = models.OneToOneField(
        "administration.Etablissement",
        on_delete=models.CASCADE,
        related_name="chef"
    )


class Caissier(Utilisateur):
    date_embauche = models.DateField()
    etablissement = models.ForeignKey(
        "administration.Etablissement",
        on_delete=models.CASCADE,
        related_name="caissiers"
    )


class Censeur(Utilisateur):
    date_embauche = models.DateField()
    etablissement = models.OneToOneField(
        "administration.Etablissement",
        on_delete=models.CASCADE,
        related_name="censeur"
    )


class Enseignant(Utilisateur):
    grade = models.FileField(upload_to="enseignant_diplomes/", null=True, blank=True)
    

class Eleve(Utilisateur):
    date_inscription = models.DateField()
    photo = models.ImageField(upload_to="eleves_photos/", null=True, blank=True)
    diplome = models.FileField(upload_to="eleves_diplomes/", null=True, blank=True)
    #pv = models.CharField(max_length=50, unique=True)


class Parent(Utilisateur):
    lien_parent = models.CharField(max_length=50, blank=True)
    eleves = models.ManyToManyField(
        'utilisateurs.Eleve',
        through='parents.SouscriptionParent',
        related_name='parents'
    )


class ProfilEnseignant(models.Model):
    matricule = models.CharField(max_length=50, unique=True)
    enseignant = models.ForeignKey(
        Enseignant,
        on_delete=models.CASCADE,
        related_name="profils"
    )
    etablissement = models.ForeignKey(
        "administration.Etablissement",
        on_delete=models.CASCADE,
        related_name="profils_enseignants"
    )
    SPECIALITE_CHOICES = [
        ('math', 'Mathématiques'),
        ('physique', 'Physique'),
        ('chimie', 'Chimie'),
        ('français', 'Français'),
        ('anglais', 'Anglais'),
        ('histoire', 'Histoire'),
        ('svt', 'Sciences de la Vie et de la Terre'),
        ('eps', 'Éducation Physique et Sportive'),
        ('allemand', 'Allemand'),
        ('philosophie', 'Philosophie'),
    ]
    specialite = models.CharField(max_length=50, choices=SPECIALITE_CHOICES, blank=True)
    date_embauche = models.DateField()

    def __str__(self):
        return f"{self.enseignant} - {self.etablissement}"
