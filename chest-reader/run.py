"""Press F5 to open the window, then paste inventory screenshots into it with Ctrl + V.

You confirm or correct each item it finds. When you've done them all, it trains on your labels and
shows how well it does on the screenshots kept back for testing.
"""
from classifier import gamefiles, model, recipes
from classifier.labeller import PICTURES, Labeller


def main():
    if not (gamefiles.ICONS / "digits.png").exists():
        gamefiles.extract()
    if not recipes.RECIPES.exists():
        recipes.extract()
    model.SHOTS.mkdir(exist_ok=True)
    labels = model.load_labels()
    shots = sorted(p.name for p in model.SHOTS.iterdir() if p.suffix.lower() in PICTURES)
    todo = [s for s in shots if not labels.get(s, {}).get("done")]

    print("Opening the window. It may be behind this one. Close it when you're done.")
    window = Labeller(model.trained(), labels)
    window.run(todo)
    window.close()
    print(model.report(labels))
    model.trained()  # gets it ready, so the overlay's next upload is quick


if __name__ == "__main__":
    main()
