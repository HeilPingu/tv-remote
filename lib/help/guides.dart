import 'package:flutter/material.dart';

/// The help guides, in four languages.
///
/// Text format: "## " = heading, "- " = bullet, "1. " = numbered step,
/// anything else = normal paragraph. To add a topic, add a GuideTopic.
/// The ids "samsung", "androidTv", "roku" and "lg" match the TV types, so
/// the app can open the right setup guide for a TV.

const guideLanguages = {
  'it': 'Italiano',
  'en': 'English',
  'fr': 'Français',
  'es': 'Español',
};

class GuideTopic {
  const GuideTopic(this.id, this.icon, this.titles, this.bodies);

  final String id;
  final IconData icon;
  final Map<String, String> titles;
  final Map<String, String> bodies;

  String title(String lang) => titles[lang] ?? titles['en']!;
  String body(String lang) => bodies[lang] ?? bodies['en']!;
}

const List<GuideTopic> guideTopics = [
  // ───────────────────────── Getting started ─────────────────────────
  GuideTopic('start', Icons.rocket_launch_outlined, {
    'it': 'Primi passi',
    'en': 'Getting started',
    'fr': 'Premiers pas',
    'es': 'Primeros pasos',
  }, {
    'it': r"""
## Cosa serve
- Il telefono e la TV sulla stessa rete Wi-Fi.
- La TV accesa (la prima volta).

## Aggiungere una TV
1. Tocca il nome della TV in alto (oppure "Find TVs on the Wi-Fi" se non ne hai ancora).
2. Scegli "Find TVs on the Wi-Fi": dopo qualche secondo compaiono le TV con nome e tipo.
3. Toccane una, dalle un nome e salva.
4. Segui la guida del tuo tipo di TV qui sotto per accettare la connessione.

## Se la TV non viene trovata
- Scegli "Add a TV by IP address" e scrivi l'IP. Lo trovi sulla TV nelle impostazioni di rete (Rete → Stato della rete / Informazioni).
- Lascia "Type of TV" su "Detect automatically".

## Consiglio: un IP fisso
Se il router cambia l'IP della TV dopo un po', l'app non la trova più. Nelle impostazioni del router (spesso 192.168.1.1) cerca "Prenotazione DHCP" / "IP statico" e riserva l'indirizzo della TV.
""",
    'en': r"""
## What you need
- The phone and the TV on the same Wi-Fi network.
- The TV switched on (the first time).

## Add a TV
1. Tap the TV name at the top (or "Find TVs on the Wi-Fi" if you have none yet).
2. Choose "Find TVs on the Wi-Fi": after a few seconds your TVs appear with their name and type.
3. Tap one, give it a name and save.
4. Follow the guide for your type of TV below to accept the connection.

## If your TV isn't found
- Choose "Add a TV by IP address" and type the IP. You find it on the TV in the network settings (Network → Network status / About).
- Leave "Type of TV" on "Detect automatically".

## Tip: a fixed IP
If the router gives the TV a different IP after a while, the app can't find it any more. In the router's settings (often 192.168.1.1) look for "DHCP reservation" / "Static lease" and reserve the TV's address.
""",
    'fr': r"""
## Ce qu'il faut
- Le téléphone et la TV sur le même réseau Wi-Fi.
- La TV allumée (la première fois).

## Ajouter une TV
1. Touchez le nom de la TV en haut (ou "Find TVs on the Wi-Fi" si vous n'en avez pas encore).
2. Choisissez "Find TVs on the Wi-Fi" : après quelques secondes vos TV apparaissent avec leur nom et leur type.
3. Touchez-en une, donnez-lui un nom et enregistrez.
4. Suivez le guide de votre type de TV ci-dessous pour accepter la connexion.

## Si la TV n'est pas trouvée
- Choisissez "Add a TV by IP address" et tapez l'IP. Vous la trouvez sur la TV dans les paramètres réseau (Réseau → État du réseau / À propos).
- Laissez "Type of TV" sur "Detect automatically".

## Astuce : une IP fixe
Si la box donne une autre IP à la TV après un moment, l'app ne la trouve plus. Dans les réglages de la box (souvent 192.168.1.1), cherchez "Réservation DHCP" / "Bail statique" et réservez l'adresse de la TV.
""",
    'es': r"""
## Qué necesitas
- El teléfono y la TV en la misma red Wi-Fi.
- La TV encendida (la primera vez).

## Añadir una TV
1. Toca el nombre de la TV arriba (o "Find TVs on the Wi-Fi" si aún no tienes ninguna).
2. Elige "Find TVs on the Wi-Fi": en unos segundos aparecen tus TV con su nombre y tipo.
3. Toca una, ponle un nombre y guarda.
4. Sigue la guía de tu tipo de TV de abajo para aceptar la conexión.

## Si no encuentra la TV
- Elige "Add a TV by IP address" y escribe la IP. La encuentras en la TV, en los ajustes de red (Red → Estado de la red / Información).
- Deja "Type of TV" en "Detect automatically".

## Consejo: una IP fija
Si el router le da otra IP a la TV pasado un tiempo, la app ya no la encuentra. En los ajustes del router (a menudo 192.168.1.1) busca "Reserva DHCP" / "IP estática" y reserva la dirección de la TV.
""",
  }),

  // ───────────────────────── Samsung ─────────────────────────
  GuideTopic('samsung', Icons.tv, {
    'it': 'Configurare una TV Samsung',
    'en': 'Setting up a Samsung TV',
    'fr': 'Configurer une TV Samsung',
    'es': 'Configurar una TV Samsung',
  }, {
    'it': r"""
## Prima connessione
La prima volta la TV mostra "Consentire questo dispositivo?" con il nome dell'app. Accetta con il telecomando della TV. L'app se lo ricorda.

## Accendere la TV dall'app
Attiva: Impostazioni → Generali → Rete → Impostazioni esperto → Accendi con dispositivo mobile.
- Così il tasto di accensione dell'app sveglia la TV anche dopo tanto tempo spenta.
- Alcuni modelli economici non ascoltano il Wi-Fi in standby profondo: con un cavo di rete funziona molto meglio.

## Scorciatoie
Edit → l'app trova da sola le app installate. Per le altre usa "Add manually" con l'ID dell'app.

## Tastiera e voce
Scrivere funziona solo dove la TV apre la tastiera di Samsung (es. il browser Internet). Netflix, YouTube e HBO Max usano una tastiera propria e la ignorano.

## Volume e "cosa c'è"
Sotto la riga di stato. L'app aperta viene riconosciuta solo se hai una scorciatoia per quell'app.
""",
    'en': r"""
## First connection
The first time, the TV shows "Allow this device?" with the app's name. Accept it with the TV's own remote. The app remembers it.

## Turning the TV on from the app
Turn on: Settings → General → Network → Expert Settings → Power On with Mobile.
- The app's power button then wakes the TV even after a long time off.
- Some cheaper models don't listen to Wi-Fi in deep standby: an Ethernet cable makes it much more reliable.

## Shortcuts
Edit → the app finds the installed apps by itself. For other apps use "Add manually" with the app ID.

## Keyboard and voice
Typing only works where the TV opens Samsung's own keyboard (e.g. the Internet browser). Netflix, YouTube and HBO Max use their own keyboard and ignore it.

## Volume and "what's on"
Shown under the status line. The open app is recognised only if you have a shortcut for it.
""",
    'fr': r"""
## Première connexion
La première fois, la TV affiche "Autoriser cet appareil ?" avec le nom de l'app. Acceptez avec la télécommande de la TV. L'app s'en souvient.

## Allumer la TV depuis l'app
Activez : Paramètres → Général → Réseau → Paramètres experts → Allumer avec un mobile.
- Le bouton marche/arrêt de l'app réveille alors la TV même après une longue veille.
- Certains modèles d'entrée de gamme n'écoutent pas le Wi-Fi en veille profonde : avec un câble réseau c'est bien plus fiable.

## Raccourcis
Edit → l'app trouve seule les applications installées. Pour les autres, utilisez "Add manually" avec l'ID de l'application.

## Clavier et voix
La saisie ne marche que là où la TV ouvre le clavier de Samsung (ex. le navigateur Internet). Netflix, YouTube et HBO Max utilisent leur propre clavier et l'ignorent.

## Volume et "en cours"
Affichés sous la ligne d'état. L'application ouverte n'est reconnue que si vous avez un raccourci pour elle.
""",
    'es': r"""
## Primera conexión
La primera vez, la TV muestra "¿Permitir este dispositivo?" con el nombre de la app. Acéptalo con el mando de la TV. La app lo recuerda.

## Encender la TV desde la app
Activa: Ajustes → General → Red → Ajustes de experto → Encender con móvil.
- Así el botón de encendido de la app despierta la TV incluso tras mucho tiempo apagada.
- Algunos modelos económicos no escuchan el Wi-Fi en reposo profundo: con un cable de red funciona mucho mejor.

## Accesos directos
Edit → la app encuentra sola las apps instaladas. Para otras usa "Add manually" con el ID de la app.

## Teclado y voz
Escribir solo funciona donde la TV abre el teclado de Samsung (p. ej. el navegador Internet). Netflix, YouTube y HBO Max usan su propio teclado y lo ignoran.

## Volumen y "qué se ve"
Debajo de la línea de estado. La app abierta solo se reconoce si tienes un acceso directo para ella.
""",
  }),

  // ───────────────────────── Android / Google TV ─────────────────────────
  GuideTopic('androidTv', Icons.smart_display_outlined, {
    'it': 'Configurare una Android TV / Google TV',
    'en': 'Setting up an Android TV / Google TV',
    'fr': 'Configurer une Android TV / Google TV',
    'es': 'Configurar una Android TV / Google TV',
  }, {
    'it': r"""
Vale per: TCL, Sony, Philips, Hisense, Xiaomi e altre TV con Android TV o Google TV, e Chromecast con Google TV.

## Abbinamento (una volta)
1. Aggiungi la TV (Find TVs).
2. Tocca "Pair with TV".
3. Sulla TV compare un codice di 6 caratteri (numeri e lettere A–F): scrivilo nell'app.
La prima volta l'app impiega qualche secondo a preparare il suo certificato di sicurezza.

## Accensione
Queste TV restano raggiungibili in standby: il tasto di accensione funziona direttamente.

## Scorciatoie
Le Android TV non dicono quali app sono installate: in Edit spunta quelle che la TV ha. Per un'app non in elenco usa "Add manually" con il nome del pacchetto: cerca l'app su play.google.com, l'indirizzo finisce con id=… (es. com.netflix.ninja).
Alcune app (es. HBO Max, NOW) potrebbero non aprirsi con le versioni recenti di Google Play: il telecomando si riconnette da solo.

## Tastiera e voce
Scrivono premendo i tasti delle lettere: minuscole, senza accenti. Per cercare va benissimo.

## Se l'abbinamento smette di funzionare
Se l'app dice "Try pairing again", tocca "Pair with TV" e inserisci il nuovo codice.
""",
    'en': r"""
Works with: TCL, Sony, Philips, Hisense, Xiaomi and other TVs with Android TV or Google TV, and Chromecast with Google TV.

## Pairing (once)
1. Add the TV (Find TVs).
2. Tap "Pair with TV".
3. A 6-character code (numbers and letters A–F) appears on the TV: type it in the app.
The first time, the app takes a few seconds to prepare its security certificate.

## Turning on
These TVs stay reachable in standby: the power button works directly.

## Shortcuts
Android TVs don't say which apps are installed: in Edit, tick the ones the TV has. For an app not in the list use "Add manually" with its package name: search the app on play.google.com, the address ends with id=… (e.g. com.netflix.ninja).
Some apps (e.g. HBO Max, NOW) may not open with recent Google Play versions: the remote reconnects by itself.

## Keyboard and voice
They type by pressing letter keys: lowercase, no accents. Fine for searching.

## If pairing stops working
If the app says "Try pairing again", tap "Pair with TV" and enter the new code.
""",
    'fr': r"""
Fonctionne avec : TCL, Sony, Philips, Hisense, Xiaomi et autres TV sous Android TV ou Google TV, et Chromecast avec Google TV.

## Association (une fois)
1. Ajoutez la TV (Find TVs).
2. Touchez "Pair with TV".
3. Un code de 6 caractères (chiffres et lettres A–F) s'affiche sur la TV : tapez-le dans l'app.
La première fois, l'app met quelques secondes à préparer son certificat de sécurité.

## Allumage
Ces TV restent joignables en veille : le bouton marche/arrêt fonctionne directement.

## Raccourcis
Les Android TV n'indiquent pas les applications installées : dans Edit, cochez celles que la TV possède. Pour une application absente de la liste, utilisez "Add manually" avec son nom de paquet : cherchez l'application sur play.google.com, l'adresse se termine par id=… (ex. com.netflix.ninja).
Certaines applications (ex. HBO Max, NOW) peuvent ne pas s'ouvrir avec les versions récentes de Google Play : la télécommande se reconnecte toute seule.

## Clavier et voix
Ils tapent en appuyant sur les touches des lettres : minuscules, sans accents. Parfait pour chercher.

## Si l'association ne marche plus
Si l'app indique "Try pairing again", touchez "Pair with TV" et saisissez le nouveau code.
""",
    'es': r"""
Sirve para: TCL, Sony, Philips, Hisense, Xiaomi y otras TV con Android TV o Google TV, y Chromecast con Google TV.

## Vinculación (una vez)
1. Añade la TV (Find TVs).
2. Toca "Pair with TV".
3. En la TV aparece un código de 6 caracteres (números y letras A–F): escríbelo en la app.
La primera vez la app tarda unos segundos en preparar su certificado de seguridad.

## Encendido
Estas TV siguen accesibles en reposo: el botón de encendido funciona directamente.

## Accesos directos
Las Android TV no dicen qué apps están instaladas: en Edit marca las que tiene la TV. Para una app que no está en la lista usa "Add manually" con su nombre de paquete: busca la app en play.google.com, la dirección termina con id=… (p. ej. com.netflix.ninja).
Algunas apps (p. ej. HBO Max, NOW) pueden no abrirse con las versiones recientes de Google Play: el mando se reconecta solo.

## Teclado y voz
Escriben pulsando las teclas de letras: minúsculas, sin acentos. Perfecto para buscar.

## Si la vinculación deja de funcionar
Si la app dice "Try pairing again", toca "Pair with TV" e introduce el nuevo código.
""",
  }),

  // ───────────────────────── Roku ─────────────────────────
  GuideTopic('roku', Icons.connected_tv_outlined, {
    'it': 'Configurare un Roku',
    'en': 'Setting up a Roku',
    'fr': 'Configurer un Roku',
    'es': 'Configurar un Roku',
  }, {
    'it': r"""
## Permettere l'app (una volta)
Sul Roku: Impostazioni → Sistema → Impostazioni di sistema avanzate → Controllo tramite app mobili → Accesso di rete → Predefinito (o Permissivo). Se è "Limitato" o "Disattivato", l'app viene rifiutata.

## Accensione
TV Roku: attiva Impostazioni → Sistema → Alimentazione → Avvio rapido TV. Così il tasto di accensione sveglia la TV.

## Scorciatoie
Edit mostra i canali/app installati sul Roku.

## Tastiera e voce
Funzionano nella tastiera a schermo del Roku (es. la ricerca).

## Limiti
Il Roku non comunica il livello del volume.
""",
    'en': r"""
## Allow the app (once)
On the Roku: Settings → System → Advanced system settings → Control by mobile apps → Network access → Default (or Permissive). If it's "Limited" or "Disabled", the app is refused.

## Turning on
Roku TVs: turn on Settings → System → Power → Fast TV start. Then the power button wakes the TV.

## Shortcuts
Edit lists the channels/apps installed on the Roku.

## Keyboard and voice
They work in Roku's on-screen keyboard (e.g. search).

## Limits
Roku doesn't share the volume level.
""",
    'fr': r"""
## Autoriser l'app (une fois)
Sur le Roku : Paramètres → Système → Paramètres système avancés → Contrôle par applications mobiles → Accès réseau → Par défaut (ou Permissif). S'il est sur "Limité" ou "Désactivé", l'app est refusée.

## Allumage
TV Roku : activez Paramètres → Système → Alimentation → Démarrage rapide de la TV. Le bouton marche/arrêt réveille alors la TV.

## Raccourcis
Edit liste les chaînes/applications installées sur le Roku.

## Clavier et voix
Ils fonctionnent dans le clavier à l'écran du Roku (ex. la recherche).

## Limites
Le Roku n'indique pas le niveau du volume.
""",
    'es': r"""
## Permitir la app (una vez)
En el Roku: Configuración → Sistema → Configuración avanzada del sistema → Control por apps móviles → Acceso a la red → Predeterminado (o Permisivo). Si está en "Limitado" o "Desactivado", la app es rechazada.

## Encendido
TV Roku: activa Configuración → Sistema → Energía → Inicio rápido de TV. Así el botón de encendido despierta la TV.

## Accesos directos
Edit muestra los canales/apps instalados en el Roku.

## Teclado y voz
Funcionan en el teclado en pantalla del Roku (p. ej. la búsqueda).

## Límites
El Roku no comunica el nivel del volumen.
""",
  }),

  // ───────────────────────── LG ─────────────────────────
  GuideTopic('lg', Icons.live_tv_outlined, {
    'it': 'Configurare una TV LG (webOS)',
    'en': 'Setting up an LG TV (webOS)',
    'fr': 'Configurer une TV LG (webOS)',
    'es': 'Configurar una TV LG (webOS)',
  }, {
    'it': r"""
## Prima connessione
La TV chiede di consentire l'app ("Consenti" / "Accetta"): conferma con il telecomando della TV. Non lo chiederà più.

## Accendere la TV dall'app
Attiva "Accendi tramite Wi-Fi" (a volte "Mobile TV On"): sulle TV recenti è in Impostazioni → Generali → Dispositivi → Dispositivi esterni → Accensione TV con dispositivo mobile; su quelle più vecchie in Impostazioni → Connessione → Mobile TV On. I nomi cambiano da modello a modello.

## Scorciatoie, tastiera, voce
Edit mostra le app installate sulla TV. La tastiera LG accetta il testo dall'app, quindi scrittura e ricerca vocale funzionano nella maggior parte delle app.

## Se non si connette
Sulle webOS più vecchie attiva Impostazioni → Connessione → LG Connect Apps e riprova.
""",
    'en': r"""
## First connection
The TV asks to allow the app ("Allow" / "Accept"): confirm with the TV's remote. It won't ask again.

## Turning the TV on from the app
Turn on "Turn on via Wi-Fi" (sometimes "Mobile TV On"): on recent TVs it's under Settings → General → Devices → External Devices → TV On With Mobile; on older ones under Settings → Connection → Mobile TV On. Names vary by model.

## Shortcuts, keyboard, voice
Edit lists the apps installed on the TV. LG's keyboard accepts text from the app, so typing and voice search work in most apps.

## If it doesn't connect
On older webOS, turn on Settings → Connection → LG Connect Apps and try again.
""",
    'fr': r"""
## Première connexion
La TV demande d'autoriser l'app ("Autoriser" / "Accepter") : confirmez avec la télécommande de la TV. Elle ne le redemandera plus.

## Allumer la TV depuis l'app
Activez "Allumer via le Wi-Fi" (parfois "Mobile TV On") : sur les TV récentes dans Paramètres → Général → Appareils → Appareils externes → Allumer la TV avec un mobile ; sur les plus anciennes dans Paramètres → Connexion → Mobile TV On. Les noms varient selon le modèle.

## Raccourcis, clavier, voix
Edit liste les applications installées sur la TV. Le clavier LG accepte le texte de l'app : la saisie et la recherche vocale marchent dans la plupart des applications.

## Si elle ne se connecte pas
Sur les anciens webOS, activez Paramètres → Connexion → LG Connect Apps et réessayez.
""",
    'es': r"""
## Primera conexión
La TV pide permitir la app ("Permitir" / "Aceptar"): confírmalo con el mando de la TV. No volverá a preguntarlo.

## Encender la TV desde la app
Activa "Encender mediante Wi-Fi" (a veces "Mobile TV On"): en las TV recientes está en Configuración → General → Dispositivos → Dispositivos externos → Encender TV con móvil; en las más antiguas en Configuración → Conexión → Mobile TV On. Los nombres cambian según el modelo.

## Accesos directos, teclado, voz
Edit muestra las apps instaladas en la TV. El teclado de LG acepta texto desde la app, así que escribir y la búsqueda por voz funcionan en la mayoría de apps.

## Si no se conecta
En webOS antiguos activa Configuración → Conexión → LG Connect Apps y vuelve a intentarlo.
""",
  }),

  // ───────────────────────── Using the remote ─────────────────────────
  GuideTopic('using', Icons.settings_remote_outlined, {
    'it': 'Usare il telecomando',
    'en': 'Using the remote',
    'fr': 'Utiliser la télécommande',
    'es': 'Usar el mando',
  }, {
    'it': r"""
## Tasti
- Tieni premuti volume, frecce o canali per ripetere.
- Accensione: spegne la TV; se la TV è spenta prova a svegliarla.
- I tasti del volume del telefono cambiano il volume della TV mentre sei connesso (si disattiva in Settings).

## Numero del canale
Tocca il tastierino (123) sopra il telecomando, scrivi il numero e tocca Go. Gli ultimi canali compaiono come tasti rapidi.

## Touchpad
Passa al touchpad con l'icona della mano sopra il telecomando: scorri per muoverti, tocca per OK.

## Tastiera e ricerca vocale
Prima apri una casella di ricerca sulla TV, poi tocca la tastiera o il microfono.

## Scorciatoie
Tocca per aprire un'app sulla TV. Tieni premuto per l'icona ufficiale, una tua immagine o per rimuoverla.

## Modalità completa
L'icona ⛶ in alto: solo il telecomando. Il pallino nell'angolo mostra la connessione (verde = connesso).

## Timer di spegnimento
L'icona della luna: la TV si spegne dopo il tempo scelto, anche con l'app chiusa.
""",
    'en': r"""
## Buttons
- Hold volume, arrows or channels to repeat.
- Power: turns the TV off; if the TV is off, it tries to wake it.
- The phone's own volume buttons change the TV volume while connected (turn off in Settings).

## Channel number
Tap the dial pad (123) above the remote, type the number and tap Go. Recent channels appear as quick buttons.

## Touchpad
Switch with the hand icon above the remote: swipe to move, tap for OK.

## Keyboard and voice search
First open a search box on the TV, then tap the keyboard or the microphone.

## Shortcuts
Tap to open an app on the TV. Long-press for the official icon, your own picture, or to remove it.

## Full mode
The ⛶ icon at the top: only the remote. The dot in the corner shows the connection (green = connected).

## Sleep timer
The moon icon: the TV turns off after the chosen time, even with the app closed.
""",
    'fr': r"""
## Touches
- Maintenez volume, flèches ou chaînes pour répéter.
- Marche/arrêt : éteint la TV ; si la TV est éteinte, essaie de la réveiller.
- Les touches de volume du téléphone changent le volume de la TV quand vous êtes connecté (désactivable dans Settings).

## Numéro de chaîne
Touchez le pavé (123) au-dessus de la télécommande, tapez le numéro et touchez Go. Les dernières chaînes apparaissent en accès rapide.

## Pavé tactile
Basculez avec l'icône de la main au-dessus de la télécommande : glissez pour bouger, touchez pour OK.

## Clavier et recherche vocale
Ouvrez d'abord un champ de recherche sur la TV, puis touchez le clavier ou le micro.

## Raccourcis
Touchez pour ouvrir une application sur la TV. Appui long pour l'icône officielle, votre image, ou pour la supprimer.

## Mode plein écran
L'icône ⛶ en haut : seulement la télécommande. Le point dans le coin indique la connexion (vert = connecté).

## Minuterie d'arrêt
L'icône de la lune : la TV s'éteint après la durée choisie, même app fermée.
""",
    'es': r"""
## Botones
- Mantén pulsados volumen, flechas o canales para repetir.
- Encendido: apaga la TV; si la TV está apagada, intenta despertarla.
- Los botones de volumen del teléfono cambian el volumen de la TV mientras estás conectado (se desactiva en Settings).

## Número de canal
Toca el teclado numérico (123) encima del mando, escribe el número y toca Go. Los últimos canales aparecen como botones rápidos.

## Touchpad
Cambia con el icono de la mano encima del mando: desliza para moverte, toca para OK.

## Teclado y búsqueda por voz
Primero abre un cuadro de búsqueda en la TV, luego toca el teclado o el micrófono.

## Accesos directos
Toca para abrir una app en la TV. Mantén pulsado para el icono oficial, tu propia imagen o para quitarlo.

## Modo completo
El icono ⛶ arriba: solo el mando. El punto en la esquina muestra la conexión (verde = conectado).

## Temporizador de apagado
El icono de la luna: la TV se apaga tras el tiempo elegido, incluso con la app cerrada.
""",
  }),

  // ───────────────────────── Customizing ─────────────────────────
  GuideTopic('customize', Icons.palette_outlined, {
    'it': 'Personalizzare',
    'en': 'Customizing',
    'fr': 'Personnaliser',
    'es': 'Personalizar',
  }, {
    'it': r"""
## Tasti
Settings → Customize buttons:
- Griglia: tieni premuto e trascina per spostare, − per togliere, cella vuota per aggiungere. Da 3 a 5 colonne.
- Libero: trascina dove vuoi, tocca per cambiare la dimensione o eliminare.
- Cursore "Button size": fa stare tutto il telecomando nello schermo.
- Reset rimette tutto com'era.

## Scorciatoie dentro il telecomando
Settings → Where shortcuts appear → As buttons inside the remote. Poi aggiungile in Customize buttons → + → Apps.

## Temi
Settings → Theme: temi pronti o i colori del tuo telefono.
""",
    'en': r"""
## Buttons
Settings → Customize buttons:
- Grid: hold and drag to move, − to remove, empty cell to add. 3 to 5 columns.
- Free: drag anywhere, tap to resize or delete.
- "Button size" slider: makes the whole remote fit on the screen.
- Reset puts everything back.

## Shortcuts inside the remote
Settings → Where shortcuts appear → As buttons inside the remote. Then add them in Customize buttons → + → Apps.

## Themes
Settings → Theme: ready-made themes or your phone's colours.
""",
    'fr': r"""
## Touches
Settings → Customize buttons :
- Grille : maintenez et glissez pour déplacer, − pour retirer, case vide pour ajouter. De 3 à 5 colonnes.
- Libre : glissez où vous voulez, touchez pour redimensionner ou supprimer.
- Curseur "Button size" : fait tenir toute la télécommande à l'écran.
- Reset remet tout comme avant.

## Raccourcis dans la télécommande
Settings → Where shortcuts appear → As buttons inside the remote. Puis ajoutez-les dans Customize buttons → + → Apps.

## Thèmes
Settings → Theme : thèmes prêts ou les couleurs de votre téléphone.
""",
    'es': r"""
## Botones
Settings → Customize buttons:
- Cuadrícula: mantén pulsado y arrastra para mover, − para quitar, celda vacía para añadir. De 3 a 5 columnas.
- Libre: arrastra donde quieras, toca para cambiar el tamaño o eliminar.
- Control "Button size": hace que todo el mando quepa en la pantalla.
- Reset lo deja todo como estaba.

## Accesos directos dentro del mando
Settings → Where shortcuts appear → As buttons inside the remote. Luego añádelos en Customize buttons → + → Apps.

## Temas
Settings → Theme: temas listos o los colores de tu teléfono.
""",
  }),

  // ───────────────────────── Troubleshooting ─────────────────────────
  GuideTopic('trouble', Icons.build_outlined, {
    'it': 'Risolvere i problemi',
    'en': 'Troubleshooting',
    'fr': 'Résoudre les problèmes',
    'es': 'Solucionar problemas',
  }, {
    'it': r"""
## L'app non si connette
- Telefono e TV sulla stessa rete Wi-Fi? (Le reti "ospiti" spesso impediscono ai dispositivi di vedersi.)
- La TV è accesa? Prova il tasto ↻ in alto.
- È cambiato l'IP della TV? Modifica la TV o usa Find TVs.

## La TV non si accende
Guarda la guida della tua TV: l'impostazione "accendi tramite Wi-Fi / dispositivo mobile" deve essere attiva. Alcuni modelli non si svegliano dallo standby profondo via Wi-Fi.

## Qualcos'altro non va
Settings → Connection log: ripeti il problema, tocca Copia e invialo a chi ti aiuta con l'app.

## Aggiornamenti
Quando esce una nuova versione l'app te la propone all'apertura (o Settings → Check for updates). Le TV e le impostazioni restano.
""",
    'en': r"""
## The app can't connect
- Phone and TV on the same Wi-Fi? ("Guest" networks often stop devices from seeing each other.)
- Is the TV on? Try the ↻ button at the top.
- Did the TV's IP change? Edit the TV or use Find TVs.

## The TV doesn't turn on
See your TV's guide: the "turn on via Wi-Fi / mobile" setting must be on. Some models can't wake from deep standby over Wi-Fi.

## Something else is wrong
Settings → Connection log: repeat the problem, tap Copy and send it to whoever helps you with the app.

## Updates
When a new version is out, the app offers it when you open it (or Settings → Check for updates). Your TVs and settings stay.
""",
    'fr': r"""
## L'app ne se connecte pas
- Téléphone et TV sur le même Wi-Fi ? (Les réseaux "invités" empêchent souvent les appareils de se voir.)
- La TV est-elle allumée ? Essayez le bouton ↻ en haut.
- L'IP de la TV a changé ? Modifiez la TV ou utilisez Find TVs.

## La TV ne s'allume pas
Voir le guide de votre TV : le réglage "allumer via Wi-Fi / mobile" doit être activé. Certains modèles ne se réveillent pas de la veille profonde par Wi-Fi.

## Autre problème
Settings → Connection log : reproduisez le problème, touchez Copier et envoyez-le à la personne qui vous aide avec l'app.

## Mises à jour
Quand une nouvelle version sort, l'app la propose à l'ouverture (ou Settings → Check for updates). Vos TV et réglages restent.
""",
    'es': r"""
## La app no se conecta
- ¿Teléfono y TV en la misma Wi-Fi? (Las redes de "invitados" a menudo impiden que los dispositivos se vean.)
- ¿La TV está encendida? Prueba el botón ↻ de arriba.
- ¿Cambió la IP de la TV? Edita la TV o usa Find TVs.

## La TV no se enciende
Mira la guía de tu TV: el ajuste "encender por Wi-Fi / móvil" debe estar activado. Algunos modelos no despiertan del reposo profundo por Wi-Fi.

## Otro problema
Settings → Connection log: repite el problema, toca Copiar y envíalo a quien te ayude con la app.

## Actualizaciones
Cuando sale una nueva versión la app te la ofrece al abrirla (o Settings → Check for updates). Tus TV y ajustes se mantienen.
""",
  }),
];
