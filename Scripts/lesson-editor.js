(function () {
    'use strict';
    const container = document.getElementById('lesson-sections');
    const message = document.getElementById('upload-message');
    let nextSection = 0, nextBlock = 0;
    const mb = 1024 * 1024;
    function button(label, action, parent) {
        const element = document.createElement('button');
        element.type = 'button'; element.textContent = label;
        element.addEventListener('click', action); parent.appendChild(element); return element;
    }
    function hidden(name, value, parent) {
        const input = document.createElement('input'); input.type = 'hidden'; input.name = name; input.value = value;
        parent.appendChild(input); return input;
    }
    function validate() {
        let total = 0, error = '';
        container.querySelectorAll('input[type=file]').forEach(input => {
            const file = input.files[0]; if (!file) return;
            const limit = input.dataset.kind === 'image' ? 20 : 1000;
            total += file.size;
            if (!error && file.size > limit * mb) error = 'This ' + input.dataset.kind + ' exceeds ' + limit + ' MB. Choose a smaller file.';
        });
        if (!error && total > 1000 * mb) error = 'Total uploads exceed 1,000 MB. Choose smaller files.';
        message.textContent = error; message.hidden = !error; return !error;
    }
    function update() {
        const sections = Array.from(container.children);
        document.getElementById('section-order').value = sections.map(section => section.dataset.key).join(',');
        document.getElementById('section-count').textContent = sections.length + ' / 30 sections';
        document.getElementById('add-section').disabled = sections.length >= 30;
        sections.forEach((section, index) => {
            section.querySelector('legend').textContent = 'Section ' + (index + 1);
            const blocks = Array.from(section.querySelector('.section-blocks').children);
            section.querySelector('.block-order').value = blocks.map(block => block.dataset.key).join(',');
            section.querySelectorAll('.section-toolbox button').forEach(control => { control.disabled = blocks.length >= 60; });
            blocks.forEach((block, position) => {
                block.querySelector('.block-caption').textContent = (position + 1) + '. ' + block.dataset.kind;
                block.querySelector('[data-move=up]').disabled = position === 0;
                block.querySelector('[data-move=down]').disabled = position === blocks.length - 1;
            });
        }); validate();
    }
    function move(row, direction) {
        const parent = row.parentElement;
        if (direction === 'up' && row.previousElementSibling) parent.insertBefore(row, row.previousElementSibling);
        if (direction === 'down' && row.nextElementSibling) parent.insertBefore(row.nextElementSibling, row);
        update();
    }
    function addBlock(section, data) {
        const list = section.querySelector('.section-blocks');
        if (list.children.length >= 60) return;
        const key = nextBlock++, suffix = section.dataset.key + '_' + key;
        const block = document.createElement('div'); block.className = 'lesson-content-block';
        block.dataset.key = key; block.dataset.kind = data.Type;
        const toolbar = document.createElement('div'); toolbar.className = 'block-toolbar';
        const caption = document.createElement('strong'); caption.className = 'block-caption'; toolbar.appendChild(caption);
        button('Move up', () => move(block, 'up'), toolbar).dataset.move = 'up';
        button('Move down', () => move(block, 'down'), toolbar).dataset.move = 'down';
        button('Remove block', () => { if (confirm('Remove this content block?')) { block.remove(); update(); } }, toolbar);
        block.appendChild(toolbar);
        hidden('blockType_' + suffix, data.Type, block);
        const label = document.createElement('label'); label.htmlFor = 'block-' + suffix;
        if (data.Type === 'text') {
            label.textContent = 'Text'; block.appendChild(label);
            const text = document.createElement('textarea'); text.id = label.htmlFor; text.name = 'blockText_' + suffix;
            text.rows = 5; text.maxLength = 20000; text.value = data.Text || ''; block.appendChild(text);
        } else {
            label.textContent = data.Type === 'image' ? 'Insert image' : 'Insert video'; block.appendChild(label);
            const input = document.createElement('input'); input.type = 'file'; input.id = label.htmlFor;
            input.name = 'blockFile_' + suffix; input.dataset.kind = data.Type;
            input.accept = data.Type === 'image' ? 'image/jpeg,image/png' : 'video/mp4'; block.appendChild(input);
            hidden('blockMedia_' + suffix, data.MediaID || 0, block);
            if (data.MediaID) {
                const preview = document.createElement(data.Type === 'image' ? 'img' : 'video');
                preview.src = '../LessonMedia.ashx?id=' + data.MediaID;
                if (data.Type === 'image') { preview.alt = 'Current section image'; preview.loading = 'lazy'; }
                else { preview.controls = true; preview.preload = 'metadata'; }
                block.appendChild(preview);
                const note = document.createElement('p'); note.textContent = 'Current file is kept unless you choose a replacement or remove this block.'; block.appendChild(note);
            }
        }
        list.appendChild(block); update();
    }
    function addSection(data) {
        if (container.children.length >= 30) return;
        const key = nextSection++;
        const section = document.createElement('fieldset'); section.dataset.key = key;
        section.innerHTML = '<legend></legend><label for="section-title-' + key + '">Section title</label>' +
            '<input id="section-title-' + key + '" name="sectionTitle_' + key + '" maxlength="150" />' +
            '<div class="section-editor-layout"><div class="section-blocks"></div><aside class="section-toolbox" aria-label="Section content toolbox"><strong>Add content</strong></aside></div>';
        section.querySelector('input').value = data.Title || '';
        hidden('sectionId_' + key, data.SectionID || 0, section);
        hidden('blockOrder_' + key, '', section).className = 'block-order';
        const toolbox = section.querySelector('.section-toolbox');
        [['+ Text box','text'],['+ Image','image'],['+ Video','video']].forEach(item => button(item[0], () => addBlock(section, {Type:item[1]}), toolbox));
        const controls = document.createElement('div'); controls.className = 'section-controls'; section.appendChild(controls);
        button('Move section up', () => move(section, 'up'), controls);
        button('Move section down', () => move(section, 'down'), controls);
        button('Remove section', () => { if (confirm('Remove this section and all its blocks?')) { section.remove(); update(); } }, controls);
        container.appendChild(section);
        const blocks = data.Blocks && data.Blocks.length ? data.Blocks : [];
        if (!blocks.length && data.Body) blocks.push({Type:'text',Text:data.Body});
        if (!blocks.length) blocks.push({Type:'text',Text:''});
        blocks.forEach(block => addBlock(section, block)); update();
    }
    container.addEventListener('change', event => { if (event.target.type === 'file') validate(); });
    container.closest('form').addEventListener('submit', event => {
        update();
        if (!validate()) { event.preventDefault(); message.focus(); }
    });
    const initial = JSON.parse(document.getElementById('section-data').textContent);
    initial.forEach(addSection); if (!initial.length) addSection({});
    document.getElementById('add-section').onclick = () => addSection({});
})();
