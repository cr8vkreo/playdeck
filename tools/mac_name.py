#!/usr/bin/env python3
"""The name a Mac shows for the launcher, apart from the project's own name.

Godot takes the app's name, and the folder players' games and saves lie in,
from the same setting. That folder must never move, so the setting stays and
only what people read changes:

  mac_name.py template MACOS.ZIP NAME   the export template says NAME in the
                                        menu bar (before the export, which
                                        signs it)
  mac_name.py app IN.ZIP OUT.ZIP NAME   the finished app lies in NAME.app; its
                                        contents, and so its signature, stay
"""
import os, re, sys, zipfile

def rewrite(source, target, change):
    with zipfile.ZipFile(source) as a, zipfile.ZipFile(target, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as b:
        for i in a.infolist():
            data = a.read(i)
            i.filename, data = change(i.filename, data)
            b.writestr(i, data)          # i keeps the date and the right to run

def template(path, name):
    done = []
    def change(file, data):
        if file.endswith('.app/Contents/Info.plist'):
            text = data.decode()
            for key in ('CFBundleName', 'CFBundleDisplayName'):
                text, n = re.subn(r'(<key>%s</key>\s*<string>)[^<]*' % key, lambda m: m[1] + name, text)
                done.append(n)
            data = text.encode()
        return file, data
    rewrite(path, path + '.new', change)
    if done != [1, 1]: sys.exit('The template looks different: %s' % done)
    os.replace(path + '.new', path)

def app(source, target, name):
    tops = {n.split('/')[0] for n in zipfile.ZipFile(source).namelist()}
    if len(tops) != 1 or not next(iter(tops)).endswith('.app'): sys.exit('Not one app: %s' % tops)
    top = tops.pop()
    rewrite(source, target, lambda file, data: (name + '.app' + file[len(top):], data))

if __name__ == '__main__':
    {'template': template, 'app': app}[sys.argv[1]](*sys.argv[2:])
