# Pixelarium

Przeglądarkowy kliker w stylu pixel art: zbieraj ryby ze skrzynek, ozdabiaj akwaria, kompletuj album i wymieniaj się rybami z innymi graczami (kody `AKW-…`).

Uruchomienie: otwórz `index.html` w przeglądarce. Jeden plik, bez zależności; zapis w localStorage.

## Ranking globalny (Supabase)
1. Załóż darmowy projekt na supabase.com.
2. SQL Editor → wklej i uruchom `ranking.sql`.
3. Project Settings → API: skopiuj *Project URL* i klucz *anon public* do stałych `RANK_URL` i `RANK_KEY` w `index.html`. Klucz anon jest publiczny z założenia, przeglądarka ma dostęp tylko do funkcji `ranking_submit` i `ranking_get`.
4. Moderacja nicków: Table Editor → `ranking` (usuń albo popraw wiersz).
