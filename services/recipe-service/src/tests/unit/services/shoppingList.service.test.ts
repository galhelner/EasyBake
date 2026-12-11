import { afterEach, describe, expect, it, jest } from '@jest/globals';

async function loadShoppingListService() {
	jest.resetModules();

	const mockUserFindUnique = jest.fn();
	const mockUserCreate = jest.fn();
	const mockIngredientFindMany = jest.fn();
	const mockIngredientFindFirst = jest.fn();
	const mockIngredientCreate = jest.fn();
	const mockIngredientUpdate = jest.fn();
	const mockShoppingListFindMany = jest.fn();
	const mockShoppingListUpsert = jest.fn();
	const mockShoppingListFindFirst = jest.fn();
	const mockShoppingListFindUnique = jest.fn();
	const mockShoppingListUpdate = jest.fn();
	const mockShoppingListDelete = jest.fn();
	const mockTransaction = jest.fn(async (ops: unknown[]) => ops);

	jest.doMock('../../../lib/prismaClient', () => ({
		__esModule: true,
		default: {
			user: {
				findUnique: mockUserFindUnique,
				create: mockUserCreate,
			},
			ingredient: {
				findMany: mockIngredientFindMany,
				findFirst: mockIngredientFindFirst,
				create: mockIngredientCreate,
				update: mockIngredientUpdate,
			},
			shoppingListItem: {
				findMany: mockShoppingListFindMany,
				upsert: mockShoppingListUpsert,
				findFirst: mockShoppingListFindFirst,
				findUnique: mockShoppingListFindUnique,
				update: mockShoppingListUpdate,
				delete: mockShoppingListDelete,
			},
			$transaction: mockTransaction,
		},
	}));

	const service = await import('../../../services/shoppingList.service');
	return {
		service,
		mockUserFindUnique,
		mockIngredientFindMany,
		mockIngredientFindFirst,
		mockIngredientCreate,
		mockIngredientUpdate,
		mockShoppingListFindMany,
		mockShoppingListUpsert,
		mockShoppingListFindFirst,
		mockShoppingListFindUnique,
		mockShoppingListUpdate,
		mockShoppingListDelete,
		mockTransaction,
	};
}

afterEach(() => {
	jest.clearAllMocks();
	jest.resetModules();
});

describe('shoppingList.service', () => {
	it('creates or upserts a shopping list item with normalized ingredient name', async () => {
		const {
			service,
			mockUserFindUnique,
			mockIngredientFindMany,
			mockShoppingListUpsert,
		} = await loadShoppingListService();
		const now = new Date();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockIngredientFindMany as any).mockResolvedValue([
			{ id: 'ing-1', name: 'sugar', nameHe: 'סוכר' },
		]);
		(mockShoppingListUpsert as any).mockResolvedValue({
			id: 'item-1',
			checked: false,
			amount: '2 cups',
			createdAt: now,
			updatedAt: now,
			ingredient: { id: 'ing-1', name: 'sugar', nameHe: 'סוכר' },
		});

		const result = await service.createShoppingListItem({
			authId: 'auth-1',
			ingredientName: '  Sugar ',
			amount: '2 cups',
		});

		expect(mockIngredientFindMany).toHaveBeenCalledWith(
			expect.objectContaining({
				where: { OR: [{ name: { in: ['sugar'] } }, { nameHe: { in: ['sugar'] } }] },
			}),
		);
		expect(result).toEqual({
			id: 'item-1',
			checked: false,
			amount: '2 cups',
			createdAt: now,
			updatedAt: now,
			ingredient: { id: 'ing-1', name: 'sugar', nameHe: 'סוכר' },
		});
	});

	it('throws 404 when deleting a non-existent shopping list item', async () => {
		const { service, mockUserFindUnique, mockShoppingListFindFirst } =
			await loadShoppingListService();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockShoppingListFindFirst as any).mockResolvedValue(null);

		await expect(service.deleteShoppingListItem('auth-1', 'missing-id')).rejects.toMatchObject({
			statusCode: 404,
			message: 'Shopping list item not found',
		});
	});
});
