# Flutter API contracts — received 2026-12-30

Source: the user's backend handoff in this conversation. Only the Flutter repository may be edited. No automatic commit/push or backend/database changes.

## Shared

Use API_BASE_URL. Development HTTPS is https://localhost:7182 on the PC; an Android device uses the current PC LAN address with the wifi profile on port 5080. Personal endpoints require the existing Bearer access token; do not send userId. Recipes, recipe details and GET /api/ingredients remain public. Empty 401/404 responses are valid. Business errors contain code/message (fridge may have only message); validation 400 can be ValidationProblemDetails.

Quantities for fridge/shopping writes: >0, <=99999999.99, at most two fractional digits. Do not convert units. nearestExpiryDate is YYYY-MM-DD or null. No fake production data or optimistic success.

## N1-5

- GET /api/fridge -> 200 array of ingredientId/name/unit/quantity/nearestExpiryDate.
- POST /api/fridge with ingredientId/quantity/nearestExpiryDate -> 201 object; duplicate 409, unknown ingredient 404, invalid quantity 400.
- PUT /api/fridge/{ingredientId} with quantity/nearestExpiryDate -> 204; replaces quantity/date, does not add; absent date means null.
- DELETE /api/fridge/{ingredientId} -> 204; missing or another account's item -> 404.
- GET /api/recipes/{id}/check -> 200 with recipeId, hasIngredientData, isEnough, ingredients, nullable code/message. Each ingredient contains ingredientId/name/unit/requiredQuantity/availableQuantity/missingQuantity/isEnough.
- Check missing/invalid recipe ingredient data -> 409 structured check with hasIngredientData=false, isEnough=false, code recipe_ingredients_missing or recipe_ingredients_invalid; missing recipe ->404. An empty list does not prove sufficiency.

## N1-6

- GET /api/shopping -> 200 ingredientId/name/unit/quantity array.
- POST /api/shopping with ingredientId/quantity ->201 new or 200 replacement; repeated same quantity is not additive.
- PUT /api/shopping/{ingredientId} with quantity ->204; DELETE same path ->204.
- POST /api/shopping/{ingredientId}/bought with actual purchased quantity ->200 ingredientId/purchasedQuantity/availableQuantity/shoppingItemRemoved. Stock increase and removal are one server transaction. Partial purchase still removes the shopping row; fresh recipe check must reflect the remaining shortage.
- Repeated/concurrent bought for an already removed row ->404 and must not add stock again. Failure 409 quantity_limit leaves stock and shopping unchanged; 503 inventory_busy is retryable.
- Add missing ingredients using fresh check rows with missingQuantity>0. Do not aggregate multiple recipes or POST quantity=0; use DELETE to remove a zero need.

## N1-7

- POST /api/recipes/{id}/cooked with a nonempty UUID requestId generated once after user confirmation. No client stock/userId.
- 200: requestId/recipeId/cookedAt/isReplay. Repeating the same account/recipe/requestId returns the same cookedAt and isReplay=true, with no additional stock deduction.
- Keep requestId for connection uncertainty, retry and inventory_busy (503). A new cooking confirmation gets a new ID.
- 409 insufficient_ingredients/recipe_ingredients_missing/recipe_ingredients_invalid includes check; render missing/invalid data and do not report success or deduct client-side. The failed attempt has no success marker, so the same ID can be retried after replenishment.
- 409 request_id_conflict means the ID succeeded for another recipe. 400 invalid_request_id, 401, 404 recipe_not_found and empty error bodies must be handled before reading check.
- Refresh inventory only after acknowledged 200. A fully consumed fridge row may remain with quantity=0.

The backend handoff reports all three stage checks passing and both new migrations applied. Flutter must independently validate its mapping and flows; this document does not claim Flutter integration or device verification.
