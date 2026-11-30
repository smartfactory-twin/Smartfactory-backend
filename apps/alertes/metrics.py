"""Prometheus metrics for SmartFactory alert events."""

from prometheus_client import Counter


alertes_creees = Counter(
    "smartfactory_alertes_total",
    "Nombre d'alertes SmartFactory créées.",
    ["severite"],
)

for _severite in ("INFORMATION", "MINEURE", "MAJEURE", "CRITIQUE"):
    alertes_creees.labels(severite=_severite)
