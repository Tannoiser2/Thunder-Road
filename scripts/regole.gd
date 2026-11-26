class_name Regole
extends RefCounted
## Le regole in italiano (riassunto fedele del regolamento Maximum Chrome).

const TESTO := """[b]COME SI VINCE[/b]
Vince chi porta per primo una delle sue auto oltre il traguardo, oppure chi resta l'ultima squadra con almeno un'auto in grado di correre.

[b]IL TABELLONE[/b]
Si corre su tre tessere di strada alla volta: coda, centro e testa. Le auto vanno da sinistra a destra. Quando un'auto esce dal davanti della tessera di testa, la tessera di coda sparisce (chi c'è sopra è eliminato, i pericoli si scartano, gli elicotteri tornano ai proprietari) e se ne aggiunge una nuova davanti.
Con 2 squadre la quinta tessera è l'ultima: compare il traguardo. Con 3 o più squadre il traguardo compare appena una squadra è fuori corsa.

[b]IL ROUND[/b]
A inizio round ognuno tira i suoi 4 dadi; il primo giocatore tira anche il dado strada. Poi si gioca a turno, tre turni a testa.
Nel tuo turno:
1. [b]Assegna[/b] un dado a un'auto in grado di correre che non hai ancora mosso in questo round. Il dado dice quante mosse fa. Se tutte le tue auto in corsa si sono già mosse, una può andare [b]per inerzia[/b]: 1 solo spazio (al massimo due volte per round).
2. [b]Comando[/b] (una volta per round): metti un altro dado su un comando della tua plancia, se il valore va bene. Si risolve prima di muovere.
3. [b]Muovi[/b]: ogni mossa va in uno dei tre spazi davanti (avanti, avanti a sinistra, avanti a destra). Bisogna usare tutte le mosse. Nel primo round si entra dal bordo posteriore della tessera di coda.
4. [b]Spara[/b] (non nel primo round): puoi colpire un veicolo nei tre spazi davanti a te.
Dopo il tuo turno, chi è nello spazio di un elicottero è eliminato.

[b]COMANDI DELLA PLANCIA BASE[/b]
Attacco aereo (qualsiasi dado): l'elicottero si posa su uno spazio vuoto e spara davanti a sé.
Nitro (1-3): l'auto guadagna mosse pari al dado.
Derapata (3-5): attraversi senza scontro il primo spazio occupato.
Ripara (6): togli un segnalino danno da una tua auto; se era fuori uso torna in corsa.

[b]DADO STRADA[/b]
Se l'auto parte da uno spazio di strada e si muove solo su strada, alla fine può aggiungere le mosse del dado strada (tutte, anche fuori strada). Non vale per l'inerzia.

[b]TERRENI[/b]
Strada e fuoristrada costano 1 mossa, il fango 2 (si entra anche con 1). Gli ostacoli (bordo giallo doppio) eliminano. Con Carneficina: melma tossica (ti fermi), vetro (scivoli di uno spazio), rampe (solo da dietro: salti avanti col dado acrobazia, di lato sei eliminata), fuoco (prendi fuoco), saline (puoi usare il dado strada comunque).

[b]PERICOLI[/b]
Sui triangoli rossi ci sono pericoli coperti: entrandoci si girano. Relitto (scontro con un'auto distrutta), mina (un danno), fango, strada, chiazza d'olio (scivoli a caso). Con Carneficina anche verme delle sabbie, terremoto, fuoco, rampa, fossa, vetro.

[b]SCONTRI[/b]
Entrando in uno spazio occupato perdi le mosse rimaste e c'è uno scontro: il dado scontro dice se si sposta chi sta sopra (chi arriva) o sotto, il dado direzione dove. Chi ha il veicolo più grande può far ritirare entrambi i dadi una volta. Se lo spostamento porta su un altro veicolo, nuovo scontro. Uscire di lato o dal retro elimina.

[b]SPARARE[/b]
Il dado di tiro mostra GRANDE (3 facce), MEDIA, MEDIA O PICCOLA, QUALSIASI. Se corrisponde alla taglia del bersaglio, colpito: il bersaglio pesca un segnalino danno e ne subisce l'effetto (sbandate, schegge, stordito, decollo...). Si può sparare anche ai relitti (che si distruggono) e alle proprie auto.

[b]DANNI[/b]
Al secondo danno l'auto è fuori uso: si gira all'indietro, non riceve dadi e non spara, ma può essere ancora tamponata. Si ripara con il comando Ripara. Chi ha tutte le auto fuori uso o eliminate esce dalla corsa.

[b]CARNEFICINA A DEVIL'S RUN[/b]
Cinque nuove tessere, nuovi pericoli, danni in fiamme ed effetti duraturi (carte che restano finché non ripari quel danno). Un'auto in fiamme tira il dado del fuoco prima di muovere: +1/+2 mosse, si spegne, oppure è eliminata.

[b]OFFICINA DEL CHOPPER[/b]
Ogni squadra sceglie un caposquadra (potere speciale e plancia di comandi propria) e riceve gettoni comando: una volta per turno ne puoi mettere uno su un comando libero (vale il numero più basso). I potenziamenti si scelgono passandosi le carte e se ne monta uno per auto."""
