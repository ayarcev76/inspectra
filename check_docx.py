import zipfile

z = zipfile.ZipFile(r'C:/Users/Александр/Inspectra/dokladnaya_zapiska.docx')
sz = z.getinfo('word/document.xml')
with open('C:/tmp/docx_check.txt', 'w') as f:
    f.write('document.xml: ' + str(sz.file_size) + ' uncompressed, ' + str(sz.compress_size) + ' compressed\n')
    f.write('Total file size: ' + str(sz.compress_size + sum(z.getinfo(n).compress_size for n in z.namelist() if n != 'word/document.xml')) + '\n')
    data = z.read('word/document.xml')
    f.write('Full document.xml size: ' + str(len(data)) + ' bytes\n')
    has_ru = b'\xd0' in data or b'\xd1' in data
    f.write('Has Russian bytes: ' + str(has_ru) + '\n')
    f.write('First 500 chars:\n')
    f.write(data[:500].decode('utf-8', errors='replace'))
    
print('Done')
