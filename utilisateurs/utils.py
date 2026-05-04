def utilisateur_a_acces(utilisateur, code_fonctionnalite):
    """
    Vérifie si un utilisateur a accès à une fonctionnalité spécifique.
    """
    return utilisateur.fonctionnalites.filter(code=code_fonctionnalite).exists()
