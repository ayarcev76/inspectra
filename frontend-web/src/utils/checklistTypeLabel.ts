export const CHECKLIST_TYPE_LABELS: Record<string, string> = {
  repair: 'Ремонтное',
  hot_work: 'Огневые работы',
  work_at_height: 'На высоте',
  gas_dangerous: 'Газоопасные',
  earth_work: 'Земляные работы',
  lifting: 'Грузоподъёмные',
  electrical: 'Электробезопасность',
  workspace: 'Рабочее место',
};

export function checklistTypeLabel(code: string): string {
  return CHECKLIST_TYPE_LABELS[code] ?? code;
}
