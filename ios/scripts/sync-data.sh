#!/bin/sh
set -eu

cd "$(dirname "$0")/.."

for deck in kanji_n5 kanji_n4 kanji kotoba_n5 kotoba_n4 kotoba; do
    cp "../data/$deck.json" "Resources/$deck.json"
done

echo "Synced JLPT decks into ios/Resources"
