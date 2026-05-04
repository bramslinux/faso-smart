from io import BytesIO
from django.template.loader import render_to_string
from weasyprint import HTML
from django.conf import settings
import os
from datetime import datetime

def generer_recu_paiement(souscription):
    """
    Génère un PDF stylé du reçu de paiement pour une souscription donnée.
    Retourne le chemin d’accès complet du fichier généré.
    """
    html_content = render_to_string(
        "administration/recu_paiement.html",
        {
            "souscription": souscription,
            "date_generation": datetime.now()
        }
    )

    # Dossier de stockage
    dossier = os.path.join(settings.MEDIA_ROOT, "recus")
    os.makedirs(dossier, exist_ok=True)

    nom_fichier = f"recu_{souscription.code_souscription}.pdf"
    chemin_complet = os.path.join(dossier, nom_fichier)

    # Génération du PDF
    HTML(string=html_content).write_pdf(chemin_complet)

    return chemin_complet
