# Qss:in — kierunek docelowego świata

Status: propozycja robocza po v0.16. Motywy kruków, witraży i klątw
pochodzą z decyzji właściciela projektu. Nazwy, fabuła i mechaniki niżej
są autorskimi propozycjami do wspólnej oceny, nie zatwierdzonym kanonem.

## Trzy zasady

1. **Świat jest pamięcią.** Gracz rozpoznaje miejsca, widzi ich wzajemne
   położenie, otwiera rzeczywiste powroty. Nie potrzebuje stałej minimapy.
2. **Światło jest informacją.** Witraż na drugim końcu galerii to nie dekoracja
   bez znaczenia: wskazuje charakter miejsca, orientację lub skutek dawnej
   decyzji. Światło może zapewniać ulgę, odsłaniać prawdę albo przyciągać
   niebezpieczeństwo.
3. **Klątwa jest wyborem, nie tylko karą.** Najpierw gracz widzi jej źródło,
   potem poznaje koszt i sposób przeciwdziałania. Nie zabieramy zdrowia ani
   postępów losowo. W docelowej grze klątwy mogą otwierać drogę, jednocześnie
   zmieniając styl walki; to wymaga osobnego playtestu.

## DNA świata: propozycja historii

Ludzie kiedyś wkładali wspomnienia do witraży, aby żadna krzywda nie została
zapomniana. Z czasem zaczęli zamykać w szkle również wstyd i winę. Kiedy
wielkie okna rozpadły się, uwolniły nie zmarłych, lecz niespełnione obietnice.
Każdy region stał się odbiciem jednego z takich zobowiązań.

Kruki nie są sługami dobra ani zła. Przenoszą odłamki wspomnień i pamiętają
drogi, które ludziom zatarły się w pamięci. Postać jest wędrowcem, który
potrafi poruszać się między tymi więzami. Nie musi zniszczyć każdej klątwy;
może zrozumieć, kto i dlaczego ją stworzył.

Nie kopiujemy postaci, scen, lore, map, animacji ani układów komnat
FromSoftware. Pożyczamy abstrakcyjne zasady dobrej orientacji, wyborów i
tempa, tworząc własne znaczenia i geometrię.

## Architektura całego projektu — hipoteza, nie finalna mapa

| Kraina | Emocja / forma | Własna funkcja i połączenia |
|---|---|---|
| Klasztor Popiołoszkła (Ashglass) | Wysoki, podzielony na kondygnacje; cisza | Miejsce nauki, dwie równorzędne ścieżki, skróty z obu stron |
| Ogrody Pękniętych Piór | Mokre czarne gałęzie i bursztynowe liście | Rozproszone grobowce; korytarz powrotny do niskiego klasztoru, ścieżka ku wieżom |
| Miasto Bez Głosu | Wysokie kamienice, szkło w bruku | Poziom ulic i mostów dachowych, powrót do wysokiego klasztoru |
| Studnie Pamięci | Głębokie pionowe szyby, fiołkowe echo | Połączenie podziemne ogrodów i miasta, ryzyko klątw |
| Wieże Szklanej Burzy | Wiatr, zimne światło, odsłonięte przejścia | Przestrzeń późniejszych dynamicznych walk, zjazd do miasta i droga w stronę finału |
| Sala Niewypowiedzianych Przysiąg | Wysokie, niemal bezbarwne wnętrze | Finał motywów pamięci; dostęp po rozwiązaniu warunku fabularnego, nie po mechanicznym odwiedzeniu całej mapy |

Nie budować wszystkich jednocześnie. Najpierw test połączeń w Ashglass,
potem jedna nowa para regionów i fizyczne pionowe powroty do znanego
miejsca. Obszary mają różną gęstość, nie tylko różną paletę.

## Kruki jako język świata

- Na początku kruk siedzi na parapecie lub słupie przy rozgałęzieniu.
  Po podejściu odfruwa w stronę prawdziwego przejścia, nie do ukrytego
  punktu w ścianie. Nie jest nachalnym znacznikiem zadania.
- W bezpiecznych miejscach odpoczywa. W przestrzeni skażonej ptactwo
  zmienia zachowanie; docelowo unika centrum klątwy lub reaguje na gracza.
- Rzadkie czarne pióra mogą być śladem zapamiętanej drogi, ale nie każda
  obecność kruka musi oznaczać przedmiot albo sekret.
- Docelowo różne zachowania, sylwetki i dźwięki, bez kopiowania konkretnych
  ptaków/fantastycznych przeciwników z istniejących gier.
- Prototyp: sześć niezależnych animowanych ptaków, lot i lądowanie w
  określonych miejscach; wciąż nie ma pełnego systemu wskazywania ścieżek
  ani AI stworzeń.

## Witraże jako czytelność bez minimapy

| Sygnał | Kolor roboczy | Druga wskazówka (nie tylko kolor) |
|---|---|---|
| Odpoczynek / oczyszczenie | Bursztyn / ciepły błękit | Zwarta latarnia, regularny krąg światła |
| Trasa górna / wiatr | Błękit | Smukłe pionowe żebra, otwarte niebo, ptaki |
| Klątwa popiołu | Fiolet | Cząstki, łamany krąg, ślady na postaci |
| Opcjonalne zagrożenie (później) | Karmazyn | Postrzępiona sylwetka, animowany sygnał ostrzegawczy |

Kolor nie może być jedyną wskazówką. Unikamy jednolitej ciemnej mgły,
która przegrywa z ASCII; zachowujemy materialne odcienie, jasne krawędzie,
czytelne stopy i broń. Zmiana kondygnacji to także zmiana kompozycji:
otwarta przestrzeń u góry, zwężenia i ciężki strop pod spodem, spokojniejsze
środowisko przy świetle. Renderer nie ma tłumić całej palety.

## Klątwy — prototyp kontra późniejsze propozycje

**Ash Veil (wdrożone w laboratorium):** fioletowe pole, narastająca ekspozycja,
do 40% wolniejsza regeneracja staminy. Wejście i próg sygnalizowane bez
stałego dodatkowego HUD-u. Wyjście stopniowo oczyszcza; latarnia/kolorowe
światło oczyszcza szybciej. Po opuszczeniu pola widoczny ślad nie znika
natychmiast. Nie powoduje utraty maksymalnego HP, monet, poziomów ani
zapisanych postępów. Jest to eksperyment balansu.

Dwie niezaimplementowane hipotezy:

- **Skaza Pióra:** po dobrowolnym przyjęciu klątwy skoki mogą odsłaniać
  ukryte kładki, ale sprint staje się bardziej kosztowny. Warunek musi
  być przewidywalny i odwracalny; nie może stanowić obowiązkowej pułapki.
- **Przysięga Szkła:** użytkownik wybiera pakt przy witrażu; ataki z
  naładowaniem silniej rezonują z klątwą, ale wymagają czasu i większego
  kosztu. Wpływ na otoczenie widoczny przed decyzją. Najpierw testować
  równowagę, zanim uznamy za system RPG.

## Reguły projektowania trasy

- Przed budową artystyczną: graf z fizycznymi wysokościami, co najmniej
  jedna pętla do znanego miejsca i możliwość powrotu po otwarciu skrótu.
- Każde większe rozgałęzienie musi mieć widoczne różnice (sylwetka,
  wysokość, kolor, odległy punkt, zagrożenie). Dwie identyczne drogi nie
  są prawdziwym wyborem.
- Pokaż obszar zanim gracz do niego dotrze. Wysokie miejsca powinny mieć
  widok na niższy poziom, nie tylko dekoracyjne tło. Nie oszukiwać
  widocznymi nieprzechodnimi drzwiami.
- Skrót otwierany od dalszej strony ma realnie zmniejszać drogę, nie
  tylko teleportować. Zaprojektować pierwsze skróty przed bossami, żeby
  ograniczyć czas ponownych prób.
- Zamiast kilometra pustego świata: gęsta przestrzeń, parę rodzajów
  zagrożeń, odmienne znaczenie powrotu. Początkowo bez obowiązkowej
  szybkiej podróży; nie wykluczać jej w większym świecie.
- Rzeczywista swoboda walki: arena ma czytelne granice, miejsca do
  zmiany dystansu, unik i powrót. Wąska kładka służy napięciu, nie
  wielkiemu nagromadzeniu ciężkich przeciwników.
- Przed każdym etapem produkcji zatwierdzić czytelność, płynność na Macu,
  drogę w obie strony i powtórną próbę. Nie sztucznie zwiększać skali.

## Materiały i wnioski

Przegląd materiałów tekstowych i wywiadów, a nie deklaracja obejrzenia
całych filmów ani skopiowania ich map.

### Dark Souls I — przestrzeń jako wiedza

- [GameBanshee — fragment wywiadu EDGE z Miyazakim (2012)](https://www.gamebanshee.com/news/106667-dark-souls-interview-v15-106667.html).
  Twórca opisuje projektowanie naturalnych przejść pomiędzy obszarami i
  stopniowej zmiany scenerii wraz ze schodzeniem/wnoszeniem się w świecie.
  Wniosek: łączniki są częścią środowiska, a nie technicznym ekranem
  zmiany lokacji. W Ashglass różnica między kryptą a galerią wynika z
  fizycznej wysokości i drogi, nie podmiany sceny.
- [Robert Boyd, Game Developer — 9 Things We Can Learn about Game Design from Dark Souls (2011)](https://www.gamedeveloper.com/design/9-things-we-can-learn-about-game-design-from-dark-souls).
  Analiza zwraca uwagę na połączenia, pionowość, zapamiętywalne miejsca i
  widoczne w oddali cele. Wniosek: skrót i rozpoznawanie punktu orientacji
  nagradzają eksplorację równie mocno jak sam przedmiot.
- [Game Maker’s Toolkit — The World Design of Dark Souls / Boss Keys](https://www.youtube.com/watch?v=QhWdBhc3Wjc).
  Materiał do dalszego przeglądu podczas specjalistycznego playtestu.
  Opis wskazuje tematy nieliniowości, orientowania gracza oraz lokalnego
  projektowania poziomów. Film nie został w całości zweryfikowany.

### Dark Souls III — kontrast i tempo walki

- [Xbox Wire — Dark Souls III Combines Beauty and Decay (2015)](https://news.xbox.com/en-us/2015/06/25/games-dark-souls-iii-combines-beauty-and-decay/).
  Przedpremierowy opis kładzie nacisk na specyfikę ruchów poszczególnych
  broni i taktyczne możliwości. Wniosek: nasza kosa i twinblade powinny
  otwierać różne rozwiązania tej samej sytuacji. Zachować kontrast
  piękna i rozkładu, ale stworzyć własne formy z kamienia, piór i szkła.
  Wydzielać momenty napięcia, walki, regeneracji i odkrycia.

- [Gematsu — omówienie wywiadu Famitsu z Miyazakim (2015)](https://www.gematsu.com/2015/06/dark-souls-iii-fewer-maps-larger-scale).
  W omówieniu wskazano szybszy, intuicyjniejszy ruch i płynniejsze przejście
  z rolla do marszu. Wniosek: zachowujemy fundament v0.16, później
  oceniamy responsywność w rzeczywistych arenach, zamiast przyspieszać
  jedynie statystyki. Przyjemny ruch dostępny od początku gry.
- [Game Developer — The Successes and Failures of Dark Souls 3’s Design (2016)](https://www.gamedeveloper.com/design/the-successes-and-failures-of-dark-souls-3-s-design).
  Jest to opinia krytyka, nie pomiar całej populacji graczy. Autor opisuje
  satysfakcję ze skrótów, lecz także frustrację z powodu trudnych do
  odczytania sekretów, kamery i ograniczeń mechanik. Wniosek: testować
  przestrzeń walki, czytelność przeszkód i sens powtórki, a nie utrudniać
  gry przez celowo niewygodne sterowanie.

### Elden Ring — wolność i tempo, nie rozmiar

- [PlayStation Blog — An interview with FromSoftware’s Hidetaka Miyazaki (2022)](https://blog.playstation.com/2022/01/28/an-interview-with-fromsoftwares-hidetaka-miyazki/).
  Wywiad opisuje trudności równoważenia swobody, kolejności postępu i
  tempa odkrywania. Twórca zwraca uwagę na dostępność alternatywnych
  sposobów podejścia do przeszkody i sensowność wyzwań. Wniosek: gracz
  może zmienić decyzję i wrócić po innej eksploracji, a porażka powinna
  dawać wiedzę, nie być wyłącznie powtórzeniem drogi.
- [Xbox Wire — Secrets of Elden Ring’s Development (2022)](https://news.xbox.com/en-us/2022/05/27/from-softwares-hidetaka-miyazaki-on-the-secrets-of-elden-rings-development/).
  Rozmowa akcentuje poczucie przygody i pokonywania trudności przy
  swobodzie eksploracji. Wniosek: większa sieć powinna dawać sensowne
  alternatywy, lecz nie budujemy ogromnej mapy kosztem zagęszczenia treści.

- [Game Developer — Narrative Design in Elden Ring (2022)](https://www.gamedeveloper.com/game-platforms/narrative-design-in-elden-ring).
  Analiza interpretuje powracające formy architektoniczne i typy
  przeciwników jako nośnik różnic kontekstu. Wniosek: nasze proceduralne
  witraże i kruki mogą powracać, ale po zmianie kontekstu gracz powinien
  zdobyć nową wiedzę, przejść nową trasę lub dokonać innego wyboru.
  Nie tworzyć identycznych prób tylko w celu zwiększenia liczby lokacji.

## Kryteria pierwszej sesji z graczem

Nie traktować tych liczb jako wyników badań: to cele do zebrania podczas
próby, bez objaśniania topologii przed startem.

- Czy gracz przy wejściu potrafi wskazać witraż jako punkt orientacyjny?
- Czy dostrzega obie drogi w rozwidleniu i może opisać, czym się różnią?
- Ile czasu po pierwszym odkryciu zajmuje powrót przez otwarty skrót?
  Czy gracz rozpoznaje nawę bez komunikatu?
- Czy po upadku rozumie miejsce odrodzenia i zachowanie otwartych przejść?
- Czy kruk sugeruje, a nie wymusza drogę? Czy jego ruch jest wyraźny
  w pięciowarstwowym ASCII?
- Czy gracz zauważa pole klątwy, zmianę regeneracji oraz oczyszczenie?
  Czy dobrowolnie wybiera inny wariant trasy zamiast irytacji?
- Po porażce zanotować czas powtórnej drogi, liczbę bezcelowych powtórek
  i subiektywną przyczynę frustracji: kamera, orientacja, nieczytelny
  zamiar przeciwnika, regeneracja, nieuniknione obrażenia lub nużący powrót.
- Osobno sprawdzić klatki na M1, kontrast dalekich obiektów w obu trybach
  siatki, widoczność kruków na niebie i postaci na tle witraża.

Kolejny krok: dopiero po wspólnej próbie wybrać, które elementy
przenosimy do kampanii.
