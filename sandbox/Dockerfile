# Dockerfile : image minimale pour executer une commande NON FIABLE dans un bac a sable.
#
# Principe : le moins de surface possible. Une base busybox (alpine), un utilisateur NON root,
# aucun outillage superflu. Le dossier de travail /work est le SEUL endroit que le wrapper montera
# en ecriture ; tout le reste de la racine tourne en lecture seule (--read-only cote wrapper).
#
# Couture : la base ne porte volontairement PAS de runtime de code (python, node, un compilateur).
# Un deploiement AJOUTE ici le runtime dont ses agents ont besoin, sans elargir les droits (rester
# non root, ne rien installer en suid). Voir le skill executer-en-bac-a-sable.
#
# Construire :  docker build -t academy-agent-sandbox:local sandbox/
# Le wrapper (run.sh) la construit tout seul si elle manque.

FROM alpine:3.20

# Utilisateur non root, sans mot de passe ni shell de connexion privilegie. uid haut et fixe, pour
# ne jamais coincider avec un compte systeme de l'hote.
RUN addgroup -S bac \
 && adduser -S -G bac -u 10001 -h /work bac \
 && mkdir -p /work \
 && chown bac:bac /work

USER bac
WORKDIR /work
ENV HOME=/work

# Pas d'ENTRYPOINT applicatif : le wrapper passe la commande a executer. Par defaut, l'image ne fait
# rien d'autre que rendre la main, pour qu'un lancement sans commande ne lance aucun traitement.
CMD ["/bin/sh", "-c", "echo 'bac a sable : aucune commande fournie' >&2 && exit 0"]
