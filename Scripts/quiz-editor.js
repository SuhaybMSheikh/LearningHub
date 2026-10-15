(function () {
    'use strict';
    const list = document.getElementById('quiz-questions'); let next = 0;
    function update() {
        const rows = Array.from(list.children);
        document.getElementById('question-order').value = rows.map(row => row.dataset.key).join(',');
        document.getElementById('question-count').textContent = rows.length + ' / 100 questions';
        document.getElementById('add-question').disabled = rows.length >= 100;
        rows.forEach((row, i) => { row.querySelector('legend').textContent = 'Question ' + (i + 1); });
    }
    function add(data) {
        if (list.children.length >= 100) return;
        const key=next++, row=document.createElement('fieldset'); row.dataset.key=key;
        row.innerHTML='<legend></legend><label for="type-'+key+'">Question type</label><select id="type-'+key+'" name="type_'+key+'"><option value="TrueFalse">True / False</option><option value="MultipleChoice">Multiple choice</option><option value="ShortAnswer">Short answer</option></select>'+
            '<p><label for="text-'+key+'">Question</label><br /><textarea id="text-'+key+'" name="text_'+key+'" rows="3" maxlength="2000"></textarea></p><div class="quiz-answer-editor"></div>';
        const type=row.querySelector('select');type.value=data.Type || 'TrueFalse';
        row.querySelector('textarea').value=data.Text || '';
        function render(answer,options) {
            const area=row.querySelector('.quiz-answer-editor');area.replaceChildren();
            let control;
            if(type.value==='MultipleChoice') {
                const label=document.createElement('label');label.htmlFor='options-'+key;label.textContent='Options (one per line, 2-6 options)';area.appendChild(label);
                const input=document.createElement('textarea');input.id=label.htmlFor;input.name='options_'+key;input.rows=6;input.value=(options || []).join('\n');area.appendChild(input);
                control=document.createElement('select');
                function choices() {const selected=control.value;control.replaceChildren();const placeholder=document.createElement('option');placeholder.value='';placeholder.textContent='Choose correct option';control.appendChild(placeholder);input.value.split('\n').slice(0,6).forEach((text,i)=>{const option=document.createElement('option');option.value=String(i+1);option.textContent=(i+1)+'. '+text;control.appendChild(option);});control.value=selected;}
                input.addEventListener('input',choices);choices();
            } else if(type.value==='TrueFalse') {
                control=document.createElement('select');['','True','False'].forEach(value=>{const option=document.createElement('option');option.value=value;option.textContent=value || 'Choose correct answer';control.appendChild(option);});
            } else {control=document.createElement('input');control.type='text';control.maxLength=500;}
            const label=document.createElement('label');label.htmlFor='answer-'+key;label.textContent=type.value==='MultipleChoice'?'Correct option':'Correct answer';area.appendChild(label);
            control.id=label.htmlFor;control.name='answer_'+key;control.value=answer || '';area.appendChild(control);
        }
        render(data.Answer,data.Options);type.addEventListener('change',()=>render('',[]));
        [['Move up',()=>{if(row.previousElementSibling)list.insertBefore(row,row.previousElementSibling);}],['Move down',()=>{if(row.nextElementSibling)list.insertBefore(row.nextElementSibling,row);}],['Remove question',()=>{if(confirm('Remove this question?'))row.remove();}]].forEach(action=>{const button=document.createElement('button');button.type='button';button.textContent=action[0];button.onclick=()=>{action[1]();update();};row.appendChild(button);});
        list.appendChild(row);update();
    }
    const initial=JSON.parse(document.getElementById('question-data').textContent);initial.forEach(add);if(!initial.length)add({});
    document.getElementById('add-question').onclick=()=>add({});
})();
