import pandas as pd

xl = pd.ExcelFile(r'C:\Users\Александр\.gigacode-desktop\uploads\1794769735051-___-__________________________________.xlsx')

with open('C:/tmp/cl_full.txt', 'w', encoding='utf-8') as f:
    f.write('Sheets: ' + str(xl.sheet_names) + '\n\n')
    for name in xl.sheet_names:
        df = pd.read_excel(xl, sheet_name=name, header=None)
        f.write('=== ' + name + ' (' + str(len(df)) + ' rows, ' + str(len(df.columns)) + ' cols) ===\n')
        for i in range(min(25, len(df))):
            row_vals = []
            for j in range(len(df.columns)):
                v = df.iloc[i, j]
                if pd.notna(v):
                    row_vals.append(str(v).strip())
            if row_vals:
                f.write(' | '.join(row_vals) + '\n')
        f.write('\n')

with open('C:/tmp/cl_full.txt', 'r', encoding='utf-8') as f:
    content = f.read()

print(content)
