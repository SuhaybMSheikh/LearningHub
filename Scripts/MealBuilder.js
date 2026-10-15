(function () {
    'use strict';

    function initialiseMealBuilder() {
        var cards = Array.prototype.slice.call(document.querySelectorAll('.ingredient-card'));
        var search = document.getElementById('ingredientSearch');
        var resultCount = document.getElementById('ingredientResultCount');
        var searchEmpty = document.getElementById('ingredientSearchEmpty');
        var dropZone = document.getElementById('mealDropZone');

        if (!cards.length && !dropZone) return;

        function updateResultCount() {
            var visibleCount = cards.filter(function (card) { return !card.hidden; }).length;
            if (resultCount) {
                resultCount.textContent = visibleCount + (visibleCount === 1 ? ' item' : ' items');
            }
            if (searchEmpty) {
                searchEmpty.hidden = visibleCount !== 0 || !search || search.value.trim() === '';
            }
        }

        if (search) {
            search.addEventListener('input', function () {
                var query = search.value.trim().toLowerCase();
                cards.forEach(function (card) {
                    card.hidden = query !== '' && card.getAttribute('data-search').toLowerCase().indexOf(query) === -1;
                });
                updateResultCount();
            });
        }

        cards.forEach(function (card) {
            card.addEventListener('dragstart', function (event) {
                if (!event.dataTransfer) return;
                event.dataTransfer.effectAllowed = 'copy';
                event.dataTransfer.setData('text/plain', card.getAttribute('data-food-id'));
                card.classList.add('is-dragging');
            });

            card.addEventListener('dragend', function () {
                card.classList.remove('is-dragging');
                if (dropZone) dropZone.classList.remove('is-drag-over');
            });

            var addButton = card.querySelector('.ingredient-add');
            if (addButton) {
                addButton.addEventListener('click', function () {
                    document.body.classList.add('meal-updating');
                });
            }
        });

        if (dropZone) {
            ['dragenter', 'dragover'].forEach(function (eventName) {
                dropZone.addEventListener(eventName, function (event) {
                    event.preventDefault();
                    if (event.dataTransfer) event.dataTransfer.dropEffect = 'copy';
                    dropZone.classList.add('is-drag-over');
                });
            });

            ['dragleave', 'drop'].forEach(function (eventName) {
                dropZone.addEventListener(eventName, function () {
                    dropZone.classList.remove('is-drag-over');
                });
            });

            dropZone.addEventListener('drop', function (event) {
                event.preventDefault();
                if (!event.dataTransfer) return;

                var foodId = event.dataTransfer.getData('text/plain');
                var matchingCard = cards.filter(function (card) {
                    return card.getAttribute('data-food-id') === foodId;
                })[0];
                var addButton = matchingCard && matchingCard.querySelector('.ingredient-add');

                if (addButton) {
                    document.body.classList.add('meal-updating');
                    addButton.click();
                }
            });
        }

        updateResultCount();
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initialiseMealBuilder);
    } else {
        initialiseMealBuilder();
    }
}());
