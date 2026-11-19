import pandas as pd
import sys
import traceback
import io

filepath = r'C:\Users\Александр\.gigacode-desktop\uploads\1795018525085-___-____.xlsx'

output = io.StringIO()

def out(text):
    output.write(text + '\n')
    output.flush()

try:
    xls = pd.ExcelFile(filepath)
    out("Sheets: " + str(xls.sheet_names))
    
    for sn in xls.sheet_names:
        df = pd.read_excel(xls, sheet_name=sn, header=None)
        num_rows = len(df)
        num_cols = len(df.columns)
        out("")
        out("=" * 80)
        out("НАЗВАНИЕ ЛИСТА: " + sn)
        out("ФОРМАТ: " + str(num_rows) + " строк x " + str(num_cols) + " столбцов")
        out("=" * 80)
        
        for i, row in df.iterrows():
            cells = []
            for col in df.columns:
                val = row[col]
                if pd.isna(val):
                    cells.append('')
                else:
                    cells.append(str(val))
            out("Строка " + str(i) + ": |" + "|".join(cells) + "|")
        
        out("")
    
    out("Done.")
    
except Exception as e:
    traceback.print_exc()
    sys.exit(1)

# Write to UTF-8 file
with open(r'C:\Users\Александр\Inspectra\read_output_utf8.txt', 'w', encoding='utf-8') as f:
    f.write(output.getvalue())

print("Output written to read_output_utf8.txt")
