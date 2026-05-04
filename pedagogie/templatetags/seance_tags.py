from django import template

register = template.Library()

@register.filter
def get_item(dictionary, key):
    """
    Permet d'accéder à dictionary[key] dans un template Django.
    Utile pour les dictionnaires imbriqués comme grille[horaire][jour].
    """
    if dictionary is None:
        return None
    return dictionary.get(key)
