# Voix off — « J'ai essayé de vivre normalement à Vice City »

La version livrée utilise une voix de synthèse (Kokoro, voix `ff_siwis`) comme **voix de travail**.
Pour mettre **ta voix** : enregistre les 6 répliques ci-dessous, une par fichier
(`l1.wav` … `l6.wav`, mono ou stéréo, n'importe quelle fréquence), mets-les dans un dossier et relance :

```bash
python SHORT_JOURNEE_NORMALE/short.py --long GTA6_VIDEO_FINALE_SANS_VOIX.mp4 --dyn short_dynamique.mp4 --wide gta6_1_day_left_16x9.mp4 --tts DOSSIER_DE_TA_VOIX
```

Les silences au début et à la fin de chaque fichier sont coupés automatiquement, et les sous-titres se recalent sur ta voix.

| Fichier | Départ | Durée visée | Texte | Ton |
|---|---|---|---|---|
| l1 | 0,25 s | ≤ 4,5 s | Aujourd'hui, j'ai décidé de vivre une journée parfaitement normale dans GTA 6. | Posé, content de toi, un petit sourire dans la voix sur « parfaitement normale » |
| l2 | 5,00 s | ≤ 3,8 s | Pas d'embrouilles, pas de police, pas de problèmes… juste profiter de la ville. | Détendu, tu énumères ; le « juste profiter » est presque soupiré |
| l3 | 10,55 s | ≤ 2,4 s | Bon… je crois que j'ai fait une petite erreur. | Pause après « Bon… », gêné, à moitié amusé |
| l4 | 17,10 s | ≤ 2,2 s | Et évidemment, ça ne pouvait pas s'arrêter là… | Plus rapide, blasé |
| l5 | 20,40 s | ≤ 3,5 s | Vice City, vous êtes vraiment incapables de me laisser tranquille. | Rapide, agacé, comme si tu parlais à la ville |
| l6 | 26,75 s | ≤ 2,5 s | BON. C'EST TERMINÉ. JE NE SORS PLUS DE CHEZ MOI. | Énervé, phrases courtes et sèches — ça doit finir avant l'explosion (29,4 s) |

Conseils : parle comme si tu racontais l'histoire à un pote (pas de voix de documentaire), téléphone à
15–20 cm de la bouche, pièce calme. Le rythme accélère à partir de l4.
