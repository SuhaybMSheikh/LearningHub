(function () {
    'use strict';

    // The builder lives in an UpdatePanel, so its markup is replaced after every
    // add/remove. This state is carried across those partial updates.
    var savedState = { search: '', openIds: [], listScroll: 0 };
    var messageTimer = 0;

    function initialiseMealBuilder() {
        var cards = Array.prototype.slice.call(document.querySelectorAll('.ingredient-card'));
        var sections = Array.prototype.slice.call(document.querySelectorAll('.ingredient-section'));
        var search = document.getElementById('ingredientSearch');
        var resultCount = document.getElementById('ingredientResultCount');
        var searchEmpty = document.getElementById('ingredientSearchEmpty');
        var list = document.getElementById('ingredientList');
        var dropZone = document.getElementById('mealDropZone');

        document.body.classList.remove('meal-updating');
        if (!cards.length && !dropZone) return;

        function applySearch() {
            var query = search ? search.value.trim().toLowerCase() : '';
            cards.forEach(function (card) {
                card.hidden = query !== '' && card.getAttribute('data-search').toLowerCase().indexOf(query) === -1;
            });

            sections.forEach(function (section) {
                var sectionCards = Array.prototype.slice.call(section.querySelectorAll('.ingredient-card'));
                var visible = sectionCards.filter(function (card) { return !card.hidden; }).length;
                var count = section.querySelector('.ingredient-section-count');
                if (count) count.textContent = visible;
                section.hidden = query !== '' && visible === 0;
            });

            var visibleCount = cards.filter(function (card) { return !card.hidden; }).length;
            if (resultCount) {
                resultCount.textContent = visibleCount + (visibleCount === 1 ? ' item' : ' items');
            }
            if (searchEmpty) {
                searchEmpty.hidden = visibleCount !== 0 || query === '';
            }
        }

        function getAddButton(card) {
            var button = card && card.querySelector('.ingredient-add');
            // Disabled LinkButtons render without an href.
            return button && button.getAttribute('href') ? button : null;
        }

        if (search) {
            search.value = savedState.search;
            search.addEventListener('input', applySearch);
        }

        cards.forEach(function (card) {
            if (savedState.openIds.indexOf(card.getAttribute('data-food-id')) !== -1) card.open = true;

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

            var addButton = getAddButton(card);
            if (addButton) {
                addButton.addEventListener('click', function () {
                    document.body.classList.add('meal-updating');
                });
            }
        });

        if (list) list.scrollTop = savedState.listScroll;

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
                var addButton = getAddButton(matchingCard);

                if (addButton) {
                    document.body.classList.add('meal-updating');
                    addButton.click();
                }
            });
        }

        showMessage();
        applySearch();
    }

    // Status messages appear as a toast so the panels below never shift.
    function showMessage() {
        var message = document.querySelector('.meal-builder-message');
        window.clearTimeout(messageTimer);
        if (!message || message.textContent.trim() === '') return;
        messageTimer = window.setTimeout(function () {
            message.classList.add('is-hiding');
        }, 4000);
    }

    function saveState() {
        var search = document.getElementById('ingredientSearch');
        var list = document.getElementById('ingredientList');
        savedState.search = search ? search.value : '';
        savedState.listScroll = list ? list.scrollTop : 0;
        savedState.openIds = Array.prototype.slice.call(document.querySelectorAll('.ingredient-card[open]'))
            .map(function (card) { return card.getAttribute('data-food-id'); });
    }

    if (window.Sys && Sys.WebForms && Sys.WebForms.PageRequestManager) {
        var requestManager = Sys.WebForms.PageRequestManager.getInstance();
        requestManager.add_beginRequest(saveState);
        requestManager.add_endRequest(function (sender, args) {
            // A failed request leaves the old markup (and its listeners) in place.
            if (args.get_error()) {
                document.body.classList.remove('meal-updating');
                return;
            }
            initialiseMealBuilder();
        });
    }

    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', initialiseMealBuilder);
    } else {
        initialiseMealBuilder();
    }
}());
