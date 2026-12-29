"""Only edit literal table values and explicit presentation arguments."""
import json
import re
from collections import defaultdict
from pathlib import Path
from tree_sitter import Language, Parser
import tree_sitter_lua

parser = Parser(Language(tree_sitter_lua.language()))
ROOT = Path(__file__).resolve().parents[1]
LOCALES = ROOT / 'locales'


def save(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, sort_keys=True, indent=2)+'\n')


def parse(path):
    root = parser.parse(path.read_bytes()).root_node
    if root.has_error:
        raise ValueError(f'Lua parse error: {path}')
    return root


def walk(node):
    yield node
    for child in node.named_children:
        yield from walk(child)


def literal(node):
    if node.type == 'string' and node.text.startswith(b'"'):
        return json.loads(node.text)
    if node.type == 'binary_expression' and node.children[1].type == '..':
        left, right = (literal(node.child_by_field_name(k)) for k in ('left','right'))
        if None not in (left,right):
            return left+right


def fields(path):
    name = b'zhCN' if path.parent.name == 'DyresToolkit' else b'zhText'
    for node in parse(path).named_children:
        if node.text.startswith(b'local '+name+b' = {'):
            for field in walk(node):
                if field.type == 'field':
                    key = literal(field.child_by_field_name('name'))
                    value = field.child_by_field_name('value')
                    if key is None or literal(value) is None:
                        raise ValueError(field.text)
                    yield key, value
            return
    raise ValueError(f'Missing translation table: {path}')


def extract():
    tables = {}
    usage = defaultdict(set)
    for path in ROOT.glob('*/Locales.lua'):
        table = {k:literal(v) for k,v in fields(path)}
        tables[path.parent.name] = table
        for k,v in table.items():
            usage[k].add(v)
    common = {k:next(iter(v)) for k,v in usage.items()
              if len(v)==1 and sum(k in t for t in tables.values())>1}
    for name, table in tables.items():
        save(LOCALES/(name+'.json'), {k:v for k,v in table.items() if k not in common})
    save(LOCALES/'Common.json', common)
    print('Shared:', len(common), 'Total:', sum(map(len,tables.values())))


def check(key, value):
    pattern = r'%(?:%|[-+ #0]*\d*(?:\.\d+)?[a-zA-Z])'
    if not isinstance(value,str) or not value or re.findall(pattern,key)!=re.findall(pattern,value):
        raise ValueError(f'Check placeholders: {key!r} => {value!r}')


def translate(folder):
    strings = json.loads((LOCALES/'Common.json').read_text())
    strings.update(json.loads((LOCALES/(folder.name+'.json')).read_text()))
    pending = {}
    requested = set()
    present = set()
    for path in folder.glob('*.lua'):
        edits = []
        data = path.read_bytes()
        if path.name == 'Locales.lua':
            for key,node in fields(path):
                present.add(key)
                if key in strings and literal(node)!=strings[key]:
                    check(key,strings[key])
                    edits.append((node.start_byte,node.end_byte,json.dumps(strings[key],ensure_ascii=False)))
        else:
            for call in walk(parse(path)):
                shield = folder.name=='DyresShieldsUp' and path.name=='Options.lua'
                if shield and call.type=='variable_declaration' and re.match(
                        rb'local (SECTION_TITLE|SIZE_LABELS|SIZE_TOOLTIPS|SIDE_LABELS|RESET_TOOLTIP|LANE_RESET_TOOLTIP|LOCKOUT_SIZE_LABEL) =',call.text):
                    for item in walk(call):
                        if item.type!='string': continue
                        key = literal(item)
                        if key in strings:
                            check(key,strings[key])
                            value = json.dumps(strings[key],ensure_ascii=False)
                            edits.append((item.start_byte,item.end_byte,
                                          f'(GetLocale() == "zhCN" and {value} or {item.text.decode()})'))
                        elif key:
                            pending.setdefault(key,[]).append(f'{path.name}:{item.start_point[0]+1}')
                if call.type != 'function_call':
                    continue
                name = call.child_by_field_name('name').text.decode()
                args = [n for n in call.child_by_field_name('arguments').named_children if n.type!='comment']
                lookup = name in ('WTF.T','DBR.T','DDT.T','ns.T')
                indexes = []
                if lookup or name.endswith((':SetText',':AddLine',':SetTitle')):
                    indexes = [0]
                elif path.name=='Options.lua':
                    indexes = {'Flag':[2,5] if folder.name=='DyresShieldsUp' else [1 if folder.name=='DyresBuffReminders' else 2],
                               'Proxy':[3], 'Settings.CreateCheckbox':[2], 'Heading':[0]}.get(name,[])
                if shield and name in ('Settings.CreateDropdown','Settings.CreateSlider'):
                    indexes = [3]
                for i in indexes:
                    if i>=len(args): continue
                    node = args[i]
                    if shield and node.type=='binary_expression' and node.children[1].type=='..':
                        # Preserve dynamic suffixes such as the active owner note.
                        parts = []
                        prefix = node
                        while prefix.type=='binary_expression' and prefix.children[1].type=='..':
                            parts.append(prefix.child_by_field_name('left'))
                            prefix=prefix.child_by_field_name('right')
                        parts.append(prefix)
                        text = [literal(part) for part in parts]
                        if all(text[:-1]) and text[-1] is None:
                            key = ''.join(text[:-1])
                            if key in strings:
                                check(key,strings[key])
                                value = json.dumps(strings[key],ensure_ascii=False)
                                end = parts[-2].end_byte
                                original = data[node.start_byte:end].decode()
                                edits.append((node.start_byte,end,f'(GetLocale() == "zhCN" and {value} or {original})'))
                            else:
                                pending.setdefault(key,[]).append(f'{path.name}:{node.start_point[0]+1}')
                            continue
                    key = literal(node)
                    if not key or not re.search('[a-z]',key) or re.search('[一-龥]',key): continue
                    if lookup and len(args)>1:
                        context = literal(args[1])
                        if context:
                            combined = key+'|'+context if name=='DBR.T' else context+'|'+key
                            if combined in strings: key = combined
                    if lookup: requested.add(key)
                    if key not in strings:
                        pending.setdefault(key,[]).append(f'{path.name}:{node.start_point[0]+1}')
                    elif not lookup and len(args)>i:
                        check(key,strings[key])
                        value = json.dumps(strings[key],ensure_ascii=False)
                        edits.append((node.start_byte,node.end_byte,
                                      f'(GetLocale() == "zhCN" and {value} or {node.text.decode()})'))
        for start,end,replacement in sorted(edits, reverse=True):
            data = data[:start]+replacement.encode()+data[end:]
        if edits: path.write_bytes(data)
    extra = (requested & strings.keys()) - present
    if extra:
        path = folder/'Locales.lua'
        text = path.read_text()
        table = 'zhCN' if folder.name=='DyresToolkit' else 'zhText'
        marker = 'local '+table+' = {'
        if marker not in text: raise ValueError(path)
        rows = []
        for key in sorted(extra):
            check(key,strings[key])
            rows.append('    ['+json.dumps(key,ensure_ascii=False)+'] = '+json.dumps(strings[key],ensure_ascii=False)+',')
        path.write_text(text.replace(marker,marker+chr(10)+chr(10).join(rows),1))
    return pending


if __name__=='__main__':
    if (LOCALES/'Common.json').exists():
        raise SystemExit('Catalog already exists. Refusing to overwrite manual translations.')
    extract()
