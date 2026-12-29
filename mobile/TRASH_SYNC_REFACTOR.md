# Trash sync: план работ

Ревью кода, добавленного PR immich-app/immich#30275 в
`lib/domain/services/trash_sync.service.dart` и
`lib/infrastructure/repositories/trash_sync.repository.dart`.

Граница PR — коммит `b24618c14`. Всё, что существовало до него, из списка
исключено, даже если замечание справедливо.

Порядок работы: сначала план правки (файлы, строки, форма), потом согласование,
потом сама правка. Ничего за пределами названного пункта.

Рабочий файл, в git не нужен.

## Открыто

- [ ] **S5. `approveReviewAssets`: расхождение между двумя вызовами.**
      `markReviewAssetsApproved` обновляет только строки со статусом `pending`,
      а `_localAssets.deleteAssets` удаляет все id без разбора.
      Отдельно: на iOS маркеры `reviewApproved` не подчищаются никогда —
      `_restoreAssets` и `_reconcileWithOSTrash` там не запускаются, поэтому
      строки копятся в таблице.

- [ ] **R6. `_recordReviewAssets` перегружен.**
      Опциональный `remoteDeletedAt` ветвит метод в трёх местах: добавление
      колонки, дополнительный `where`, тернарник внутри `DoUpdate.withExcluded`.

- [ ] **R7. Несогласованность внутри `getReviewableAssetIds`.**
      `pendingMarker` строится один раз до цикла, а `_selectedAssetsQuery()` —
      заново на каждой итерации. В `markReviewAssetsRejected` оба вынесены
      наружу.

- [ ] **R8. Стрим фильтрует по `status`, индекса по `status` нет.**
      Индекс по `checksum` и таблица существовали до PR, но новый
      `watchPendingReviewCount` фильтрует по `status` и пересчитывается на
      каждое изменение БД.

- [ ] **R9. Асимметрия auto/review не объяснена в коде.**
      `_recordAssets` отсеивает excluded-альбомы и dismissed-по-чексумме,
      добавленный PR `_recordReviewAssets` — нет. Закреплено тестом
      `trash_sync_repository_test.dart:560`, но причина в коде не названа.

## Сделано

- **Лишние преобразования по цепочкам сервис↔репозиторий.**
  `markReviewAssetsApproved` и `markTrashed` приняли `Set<String>`, защитная
  копия `assetIds.toSet()` убрана; в `approveReviewAssets` пропал промежуточный
  `toList`. Тесты репозитория переведены на сет-литералы.

- **R3.** `getRestorableAssetIds` переведён на `isInValues`.

- **R4 (часть).** `recordSoftDeletedAssets`, `recordSoftDeletedReviewAssets` —
  приведены к прошедшему времени.

- **S4 (часть).** Словарь сведён к approve/reject: `approveReviewAssets` /
  `rejectReviewAssets` в сервисе, `markReviewAssetsApproved` /
  `markReviewAssetsRejected` в репозитории.

- **R5.** Методам PR добавлены `///`-комментарии; `_recordReviewAssets` и
  `_selectedAssetsQuery` перенесены вниз, к остальному приватному.

## Отклонено

- **S1.** Извлечение `_moveToOsTrash`: затаскивало вызов с системным диалогом
  в код, вызываемый из фонового `reconcile()`.
- **S2.** Чанкинг platform channel: нативная сторона уже режет по
  `MAX_QUERY_ARGS = 900` и `MAX_CONSENT_URIS = 500`.
- **R1.** Хелперы `_writeInChunks` / `_readInChunks`: обобщение ценой читаемости.

## Разобрано — менять не надо

- **Разная проверка MANAGE_MEDIA между `_act()` и ревью.** Фон против
  интерактива, диалог согласия уместен.
- **Review без MANAGE_MEDIA удаляет, но не восстанавливает.** Намеренно.
- **Селектор режима скрыт ниже Android 12.** `sdkInt >= 31`.
- **T1. `trashedAmong` не различает «не в корзине» и «не смогли узнать».**
  Достижимо только на Android 11, где режим включить нельзя.
- **T2. Дубль проверки версии Android.** Общий метод помечен `TODO` на перенос.

## Вне PR — не трогаем

Замечания справедливы, но код существовал до `b24618c14`:
`_restoreAssets` и `_reconcileWithOSTrash` не логируют; `_act()`,
`_reconcileWithOSTrash` против `_canApplyToOsTrash`, `_repo` —
нейминг; `markRestored` и `deleteMarkers` без транзакции;
`_trashSyncAssetIdsWhere`, публичный `currentUserIdQuery()`, имена
`reconcileTrashed` и `restoreChecksums`; `//` вместо `///` у `prune*`.
