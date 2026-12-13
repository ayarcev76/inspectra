# План исправления: пустая страница инспекций + проблемы чек-листов

## Симптомы
1. **Дашборд** показывает сохранённые инспекции (включая статистику и таблицу «Последние инспекции»)
2. **Страница `/inspections`** — полностью пустая (нет данных в таблице)
3. **Заполнение чек-листов** — проблемы с сохранением/загрузкой ответов

---

## Найденные баги

### BUG #1 (КРИТИЧЕСКИЙ) — `InspectionsPage` пуста при наличии данных на Dashboard

**Файл:** `frontend-web/src/hooks/useDashboard.ts` и `frontend-web/src/pages/InspectionsPage.tsx`

Оба хука используют один API `GET /api/v1/inspections/`, но:
- `useDashboard` → query key `['dashboard']` → `getInspections({ limit: 100 })`
- `useInspections` → query key `['inspections', 'list', filters]` → `getInspections({ limit: 100, status: ... })`

Парсинг ответа правильный (`data.items || []`). Бэкенд возвращает `{total, skip, limit, items}`.

**Гипотезы почему InspectionsPage пуста:**
1. **React Query кэширование** — разные keys = разные кэши. Если данные закешированы для `['dashboard']`, но `['inspections', 'list']` делает новый запрос и получает пустой ответ (или ошибку)
2. **Статус фильтра по умолчанию** — `statusFilter = 'all'` → `useInspections(undefined)` → запрос без фильтрации. Если бэкенд возвращает пустой список — причина в БД/запросе
3. **Ошибка аутентификации/сети** — подавляется silently, `data = []` по умолчанию

**Фикс:** Добавить логирование в `InspectionsPage` для диагностики + убедиться что `useInspections` корректно обрабатывает ошибки.

---

### BUG #2 (СРЕДНИЙ) — `updateInspection` использует PUT, бэкенд ждёт PATCH

**Файл:** `frontend-web/src/api/inspections.ts`, строка 21-23
```ts
export async function updateInspection(id: string, data: Partial<InspectionCreate>) {
  const response = api.put<Inspection>(`/inspections/${id}`, data);
  return response.data;
}
```

**Бэкенд:** `backend/src/api/v1/inspections.py` строка 200:
```python
@router.patch("/{inspection_id}", response_model=InspectionOut)
```

**Последствие:** FastAPI может не сопоставить PUT запрос с PATCH маршрутом → 405 Method Not Allowed.

**Фикс:** Заменить `api.put` → `api.patch` в `updateInspection()`.

---

### BUG #3 (НИЗКИЙ) — ChecklistFiller score считает все ответы включая fail/na

**Файл:** `frontend-web/src/components/ChecklistFiller.tsx`, строка 164
```ts
const score = answeredCount > 0 ? Math.round((passedCount / answeredCount) * 100) : 0;
```

`answeredCount = Object.keys(answers).length` — считает ВСЕ ответы (pass + fail + na).
`passedCount` — только pass.

**Правильно:** score = pass / (pass + fail) * 100, или pass / total_questions * 100.

---

### BUG #4 (НИЗКИЙ) — ChecklistFiller auto-save может пропускать сохранения

**Файл:** `frontend-web/src/components/ChecklistFiller.tsx`, строка 102-106

`useEffect` на `debouncedAnswers` вызывает `handleAutoSave`. `handleAutoSave` зависит от `onSaveComplete` (строка 126). При ре-рендере из-за `onSaveComplete` в родителе — `handleAutoSave` пересоздаётся, и `debouncedAnswers` может совпасть с `lastSavedRef.current` → авто-сохранение пропустится.

**Фикс:** Убрать `onSaveComplete` из deps `handleAutoSave`, вынести в `useCallback` без этой зависимости.

---

### BUG #5 (КРИТИЧЕСКИЙ) — Отсутствуют endpoint'ы `/complete` и `/start` для инспекций

**Файл:** `frontend-web/src/api/inspections.ts`, строки 54-61
```ts
export async function completeInspection(id: string) {
  const response = api.post<Inspection>(`/inspections/${id}/complete`);
  return response.data;
}

export async function startInspection(id: string) {
  const response = api.post<Inspection>(`/inspections/${id}/start`);
  return response.data;
}
```

**Бэкенд:** `backend/src/api/v1/inspections.py` — **нет** endpoint'ов `/inspections/{id}/complete` и `/inspections/{id}/start`.

**Использование:** `InspectionDetailPage.tsx` строка 125-138 вызывает `completeInspection(inspection.id)` при нажатии "Завершить инспекцию".

**Последствие:** Кнопка "Завершить инспекцию" не работает — 404 Not Found. Инспекция не может быть завершена через UI.

**Фикс:** Добавить два endpoint'а в `backend/src/api/v1/inspections.py`:
```python
@router.post("/{inspection_id}/start", response_model=InspectionOut)
async def start_inspection(inspection_id: str, db, user):
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection: raise HTTPException(404, "Не найдена")
    if inspection.status != InspectionStatus.DRAFT.value:
        raise HTTPException(400, "Можно начать только из черновика")
    inspection.status = InspectionStatus.IN_PROGRESS.value
    inspection.started_at = datetime.now(timezone.utc)
    await db.flush()
    return inspection

@router.post("/{inspection_id}/complete", response_model=InspectionOut)
async def complete_inspection(inspection_id: str, db, user):
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection: raise HTTPException(404, "Не найдена")
    if inspection.status != InspectionStatus.IN_PROGRESS.value:
        raise HTTPException(400, "Можно завершить только активную инспекцию")
    inspection.status = InspectionStatus.COMPLETED.value
    inspection.completed_at = datetime.now(timezone.utc)
    await db.flush()
    return inspection
```

---

## План исправлений

### Шаг 1: Диагностика InspectionsPage — добавить логирование

**Файл:** `frontend-web/src/pages/InspectionsPage.tsx`

Добавить в начало компонента import `useEffect` (уже есть) и добавить логирование:
```ts
useEffect(() => {
  console.log('[InspectionsPage] data:', inspections.length, 'items, isLoading:', isLoading, 'error:', error);
  if (inspections.length > 0) console.log('[InspectionsPage] first item:', inspections[0]);
}, [inspections, isLoading, error]);
```

### Шаг 2: Фикс updateInspection — PUT → PATCH

**Файл:** `frontend-web/src/api/inspections.ts`

Изменить строку 22:
```ts
// Было:
const response = api.put<Inspection>(`/inspections/${id}`, data);
// Стало:
const response = api.patch<Inspection>(`/inspections/${id}`, data);
```

### Шаг 3: Добавить endpoint'ы /start и /complete в бэкенд

**Файл:** `backend/src/api/v1/inspections.py`

Добавить после `update_inspection` (после строки 219):
```python
@router.post("/{inspection_id}/start", response_model=InspectionOut)
async def start_inspection(
    inspection_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Начать инспекцию (DRAFT → IN_PROGRESS)."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    if inspection.status != InspectionStatus.DRAFT.value:
        raise HTTPException(status_code=400, detail="Можно начать только из черновика")
    inspection.status = InspectionStatus.IN_PROGRESS.value
    inspection.started_at = inspection.started_at or datetime.now(timezone.utc)
    await db.flush()
    await db.refresh(inspection)
    return inspection


@router.post("/{inspection_id}/complete", response_model=InspectionOut)
async def complete_inspection(
    inspection_id: str,
    db: AsyncSession = Depends(get_db),
    user: Any = Depends(get_current_user),
):
    """Завершить инспекцию (IN_PROGRESS → COMPLETED)."""
    inspection = await db.get(Inspection, UUID(inspection_id))
    if not inspection:
        raise HTTPException(status_code=404, detail="Инспекция не найдена")
    if inspection.status != InspectionStatus.IN_PROGRESS.value:
        raise HTTPException(status_code=400, detail="Можно завершить только активную инспекцию")
    inspection.status = InspectionStatus.COMPLETED.value
    inspection.completed_at = datetime.now(timezone.utc)
    await db.flush()
    await db.refresh(inspection)
    return inspection
```

### Шаг 4: Исправить score calculation в ChecklistFiller

**Файл:** `frontend-web/src/components/ChecklistFiller.tsx`, строка 164

```ts
// Было:
const score = answeredCount > 0 ? Math.round((passedCount / answeredCount) * 100) : 0;
// Стало:
const scoredCount = passedCount + violationsCount;
const score = scoredCount > 0 ? Math.round((passedCount / scoredCount) * 100) : 0;
```

### Шаг 5: Исправить auto-save deps в ChecklistFiller

**Файл:** `frontend-web/src/components/ChecklistFiller.tsx`, строка 108-126

Убрать `onSaveComplete` из deps `handleAutoSave`:
```ts
const handleAutoSave = useCallback(async () => {
  if (!data || saving) return;
  setSaving(true);
  try {
    const answersArray = Object.entries(answers).map(([item_id, answer]) => ({
      checklist_item_id: item_id,
      status: answer.status,
      na_subtype: answer.na_subtype || undefined,
      comment: answer.comment || undefined,
    }));
    const response = await saveChecklistAnswers(checklistId, answersArray);
    lastSavedRef.current = JSON.stringify(answers);
  } catch {
    // Auto-save failure - silent for now
  } finally {
    setSaving(false);
  }
}, [answers, data, checklistId, saving]); // Убрали onSaveComplete из deps
```

---

## Приоритеты

| Приоритет | Баг | Влияние |
|-----------|-----|---------|
| **P0** | #1 — InspectionsPage пуста | Пользователь видит пустую страницу |
| **P0** | #5 — Нет /start и /complete | Невозможно завершить инспекцию |
| **P1** | #2 — PUT vs PATCH | Обновление инспекций не работает |
| **P2** | #3 — score calculation | Неправильный балл в UI |
| **P2** | #4 — auto-save deps | Пропуск авто-сохранений |

---

## Проверка после исправлений

1. Открыть `/inspections` — проверить консоль браузера на лог `[InspectionsPage]`
2. Если данные есть в логе, но не отображаются — проблема в рендеринге таблицы
3. Если данных нет — проблема в API запросе (проверить Network tab)
4. Создать инспекцию → открыть → заполнить чек-лист → проверить score
5. Обновить статус инспекции — проверить что PATCH работает
