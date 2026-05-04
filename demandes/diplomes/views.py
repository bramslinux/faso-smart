import json
import requests
from django.shortcuts import redirect, render
from django.http import JsonResponse
from django.views.decorators.csrf import csrf_exempt
from django.conf import settings
from .models import Transaction

# Configuration des clés API
PAYDUNYA_ACCESS_TOKENS = {
    'PAYDUNYA-MASTER-KEY': settings.PAYDUNYA["MASTER_KEY"].strip(),
    'PAYDUNYA-PRIVATE-KEY': settings.PAYDUNYA["PRIVATE_KEY"].strip(),
    'PAYDUNYA-TOKEN': settings.PAYDUNYA["TOKEN"].strip()
}

# URL de l'API PayDunya (sandbox)
API_URL = "https://app.paydunya.com/api/v1/checkout-invoice/create"


# ---- Page web pour le client ----
def page_paiement(request):
    """
    Affiche la page web avec le formulaire client
    """
    montant = 200  # Montant affiché sur la page
    return render(request, "pay/payer.html", {"montant": montant})


# ---- Création de la facture et redirection ----
def payer(request):
    if request.method == "POST":
        montant = 200  # Montant en CFA

        # Récupérer les informations du client
        client_name = request.POST.get("client_name")
        client_email = request.POST.get("client_email")
        client_phone = request.POST.get("client_phone")

        # Créer les données de la facture
        data = {
            "invoice": {
                "total_amount": montant,
                "description": "Produit test",
                "payer_email": client_email
            },
            "store": {
                "name": "Mon Site Test",
                "tagline": "Test Paiement PayDunya"
            },
            "callback_url": settings.PAYDUNYA["IPN_URL"]
        }

        headers = {
            'Content-Type': 'application/json',
            'PAYDUNYA-MASTER-KEY': PAYDUNYA_ACCESS_TOKENS['PAYDUNYA-MASTER-KEY'],
            'PAYDUNYA-PRIVATE-KEY': PAYDUNYA_ACCESS_TOKENS['PAYDUNYA-PRIVATE-KEY'],
            'PAYDUNYA-TOKEN': PAYDUNYA_ACCESS_TOKENS['PAYDUNYA-TOKEN']
        }

        try:
            response = requests.post(API_URL, headers=headers, data=json.dumps(data))
            response_data = response.json()

            # Debug
            print("Code HTTP:", response.status_code)
            print("Réponse PayDunya:", json.dumps(response_data, indent=4))

            if response.status_code == 200 and response_data.get("response_code") == "00":
                # Sauvegarder la transaction avec infos du client
                Transaction.objects.create(
                    invoice_token=response_data["token"],
                    amount=montant,
                    client_name=client_name,
                    client_email=client_email,
                    client_phone=client_phone
                )
                return redirect(response_data["response_text"])
            else:
                message = response_data.get("description", "Erreur inconnue")
                return render(request, "pay/error.html", {"message": message})
        except Exception as e:
            return render(request, "pay/error.html", {"message": str(e)})

    # Si GET, rediriger vers la page paiement
    return redirect('page_paiement')


# ---- IPN pour mise à jour automatique du statut ----
@csrf_exempt
def ipn(request):
    if request.method == "POST":
        try:
            data = json.loads(request.body.decode("utf-8"))
            invoice_token = data.get("token") or data.get("invoice_token")

            # Mettre à jour la transaction
            tx = Transaction.objects.filter(invoice_token=invoice_token).first()
            if tx:
                status = data.get("status")
                tx.status = "completed" if status == "completed" else "failed"
                tx.save()

            return JsonResponse({"message": "Paiement traité"})
        except Exception as e:
            return JsonResponse({"error": str(e)}, status=500)
    return JsonResponse({"message": "Méthode non autorisée"}, status=405)


# ---- Vue pour afficher toutes les transactions ----
def transactions_list(request):
    transactions = Transaction.objects.all().order_by('-created_at')  # Assurez-vous que 'created_at' existe
    return render(request, "pay/transactions.html", {"transactions": transactions})
