import { afterEach, beforeEach, describe, expect, it, jest } from '@jest/globals';

type MockResponse = {
	status: ReturnType<typeof jest.fn>;
	json: ReturnType<typeof jest.fn>;
	send: ReturnType<typeof jest.fn>;
	setHeader: ReturnType<typeof jest.fn>;
};

type RecipeControllerModule = {
	createRecipe: (req: any, res: any) => Promise<void>;
	searchRecipes: (req: any, res: any) => Promise<void>;
	getRecipes: (req: any, res: any) => Promise<void>;
	getRecipeById: (req: any, res: any) => Promise<void>;
	updateRecipe: (req: any, res: any) => Promise<void>;
	deleteRecipe: (req: any, res: any) => Promise<void>;
};

type RecipeModuleLoad = {
	controller: RecipeControllerModule;
	mockAxiosPost: ReturnType<typeof jest.fn>;
	mockPrismaUserFindUnique: ReturnType<typeof jest.fn>;
	mockPrismaRecipeCreate: ReturnType<typeof jest.fn>;
	mockPrismaRecipeFindFirst: ReturnType<typeof jest.fn>;
	mockPrismaRecipeFindMany: ReturnType<typeof jest.fn>;
	mockPrismaRecipeUpdate: ReturnType<typeof jest.fn>;
	mockPrismaRecipeDelete: ReturnType<typeof jest.fn>;
	mockPrismaIngredientUpdateMany: ReturnType<typeof jest.fn>;
	mockPrismaRecipeIngredientDeleteMany: ReturnType<typeof jest.fn>;
	mockPrismaTransaction: ReturnType<typeof jest.fn>;
	mockPrismaExecuteRaw: ReturnType<typeof jest.fn>;
	mockUploadImage: ReturnType<typeof jest.fn>;
	mockDeleteImageByPublicUrl: ReturnType<typeof jest.fn>;
	mockLoggerInfo: ReturnType<typeof jest.fn>;
	mockLoggerWarn: ReturnType<typeof jest.fn>;
};

const createMockResponse = (): MockResponse => {
	const res = {
		status: jest.fn(),
		json: jest.fn(),
		send: jest.fn(),
		setHeader: jest.fn(),
	};

	res.status.mockReturnValue(res);

	return res;
};

async function loadRecipeControllerModule(): Promise<RecipeModuleLoad> {
	jest.resetModules();

	const mockAxiosPost = jest.fn();
	const mockPrismaUserFindUnique = jest.fn();
	const mockPrismaRecipeCreate = jest.fn();
	const mockPrismaRecipeFindFirst = jest.fn();
	const mockPrismaRecipeFindMany = jest.fn();
	const mockPrismaRecipeUpdate = jest.fn();
	const mockPrismaRecipeDelete = jest.fn();
	const mockPrismaIngredientUpdateMany = jest.fn();
	const mockPrismaIngredientFindMany = jest.fn(async (args?: any) => {
		const names: string[] = args?.where?.OR?.[0]?.name?.in ?? [];
		return names.map((name, idx) => ({
			id: `ing-${idx + 1}`,
			name,
			nameHe: name,
		}));
	});
	const mockPrismaRecipeIngredientDeleteMany = jest.fn();
	const mockPrismaTransaction = jest.fn(async (operations: unknown[]) => operations);
	const mockPrismaExecuteRaw = jest.fn();
	const mockUploadImage = jest.fn();
	const mockDeleteImageByPublicUrl = jest.fn();
	const mockLoggerInfo = jest.fn();
	const mockLoggerWarn = jest.fn();

	// Default axios.post mock to avoid calling the real AI service in unit tests.
	// Individual tests may override this with mockResolvedValueOnce as needed.
	mockAxiosPost.mockImplementation(async (...args: any[]) => {
		const url = typeof args[0] === 'string' ? args[0] : String(args[0]);
		if (url.includes('/embeddings')) {
			return { data: { embedding: [1, 2, 3] } };
		}
		if (url.includes('/analyze-health-score')) {
			return { data: { health_score: 50 } };
		}
		return { data: {} };
	});

	jest.doMock('axios', () => ({
		__esModule: true,
		default: {
			post: mockAxiosPost,
		},
	}));

	jest.doMock('../../../lib/prismaClient', () => ({
		__esModule: true,
		default: {
			user: {
				findUnique: mockPrismaUserFindUnique,
			},
			recipe: {
				create: mockPrismaRecipeCreate,
				findFirst: mockPrismaRecipeFindFirst,
				findMany: mockPrismaRecipeFindMany,
				update: mockPrismaRecipeUpdate,
				delete: mockPrismaRecipeDelete,
			},
			ingredient: {
				updateMany: mockPrismaIngredientUpdateMany,
				findMany: mockPrismaIngredientFindMany,
			},
			recipeIngredient: {
				deleteMany: mockPrismaRecipeIngredientDeleteMany,
			},
			$transaction: mockPrismaTransaction,
			$executeRaw: mockPrismaExecuteRaw,
		},
	}));

	jest.doMock('../../../services/storage.service', () => ({
		DEFAULT_RECIPE_IMAGE_URL: 'https://example.com/default-recipe.jpg',
		uploadImage: mockUploadImage,
		deleteImageByPublicUrl: mockDeleteImageByPublicUrl,
	}));

	jest.doMock('../../../lib/logger', () => ({
		__esModule: true,
		default: {
			info: mockLoggerInfo,
			warn: mockLoggerWarn,
			error: jest.fn(),
		},
	}));

	const controller = (await import('../../../controllers/recipe.controller')) as RecipeControllerModule;

	return {
		controller,
		mockAxiosPost,
		mockPrismaUserFindUnique,
		mockPrismaRecipeCreate,
		mockPrismaRecipeFindFirst,
		mockPrismaRecipeFindMany,
		mockPrismaRecipeUpdate,
		mockPrismaRecipeDelete,
		mockPrismaIngredientUpdateMany,
		mockPrismaRecipeIngredientDeleteMany,
		mockPrismaTransaction,
		mockPrismaExecuteRaw,
		mockUploadImage,
		mockDeleteImageByPublicUrl,
		mockLoggerInfo,
		mockLoggerWarn,
	};
}

beforeEach(() => {
	jest.restoreAllMocks();
});

afterEach(() => {
	jest.clearAllMocks();
	jest.resetModules();
});

describe('recipe controller', () => {
	it('createRecipe returns 400 on validation error', async () => {
		const { controller, mockAxiosPost, mockUploadImage } = await loadRecipeControllerModule();
		const req = {
			method: 'POST',
			originalUrl: '/recipes',
			body: { title: '', instructions: [], ingredients: [] },
			user: { id: 'auth-1' },
		};
		const res = createMockResponse();

		await controller.createRecipe(req, res);

		expect(res.status).toHaveBeenCalledWith(400);
		expect(res.json).toHaveBeenCalledWith(expect.objectContaining({ error: 'Validation error' }));
		expect(mockAxiosPost).not.toHaveBeenCalled();
		expect(mockUploadImage).not.toHaveBeenCalled();
	});

	it('createRecipe returns 201 with mapped recipe on success', async () => {
		const {
			controller,
			mockAxiosPost,
			mockPrismaRecipeCreate,
			mockPrismaIngredientUpdateMany,
			mockUploadImage,
			mockPrismaExecuteRaw,
		} = await loadRecipeControllerModule();

		mockAxiosPost
			.mockResolvedValueOnce({ data: { health_score: 82 } })
			.mockResolvedValueOnce({ data: { embedding: [1, 2, 3] } });

		mockPrismaRecipeCreate.mockResolvedValue({
			id: 'recipe-1',
			title: 'Pasta',
			instructions: ['Boil water', 'Cook pasta'],
			healthScore: 82,
			imageUrl: 'https://example.com/default-recipe.jpg',
			authorId: 'author-1',
			ingredients: [{ ingredient: { name: 'Pasta' } }],
		});
		mockPrismaIngredientUpdateMany.mockResolvedValue({ count: 1 });

		const req = {
			method: 'POST',
			originalUrl: '/recipes',
			body: {
				title: 'Pasta',
				instructions: ['Boil water', 'Cook pasta'],
				ingredients: [{ name: 'Eggs' }],
			},
			user: { id: 'auth-1' },
			file: undefined,
		};
		const res = createMockResponse();

		await controller.createRecipe(req, res);

		expect(mockUploadImage).not.toHaveBeenCalled();
		expect(mockPrismaRecipeCreate).toHaveBeenCalledWith(
			expect.objectContaining({
				data: expect.objectContaining({
					title: 'Pasta',
					healthScore: 82,
					imageUrl: 'https://example.com/default-recipe.jpg',
				}),
			})
		);
		expect(mockPrismaExecuteRaw).toHaveBeenCalled();
		expect(res.status).toHaveBeenCalledWith(201);
		expect(res.json).toHaveBeenCalledWith(
			expect.objectContaining({
				id: 'recipe-1',
				title: 'Pasta',
				authorId: 'author-1',
			})
		);
	});

	it('createRecipe skips AI health score when client provides healthScore', async () => {
		const {
			controller,
			mockAxiosPost,
			mockPrismaRecipeCreate,
			mockPrismaIngredientUpdateMany,
		} = await loadRecipeControllerModule();

		mockPrismaRecipeCreate.mockResolvedValue({
			id: 'recipe-2',
			title: 'Soup',
			instructions: ['Simmer'],
			healthScore: 71,
			imageUrl: 'https://example.com/default-recipe.jpg',
			authorId: 'author-1',
			ingredients: [{ ingredient: { name: 'Carrot' } }],
		});
		mockPrismaIngredientUpdateMany.mockResolvedValue({ count: 0 });

		const req = {
			method: 'POST',
			originalUrl: '/recipes',
			body: {
				title: 'Soup',
				instructions: ['Simmer'],
				ingredients: [{ name: 'Carrot' }],
				healthScore: 71,
			},
			user: { id: 'auth-1' },
			file: undefined,
		};
		const res = createMockResponse();

		await controller.createRecipe(req, res);

		const calledUrls = mockAxiosPost.mock.calls.map((call) => String(call[0]));
		expect(calledUrls.some((url) => url.includes('/analyze-health-score'))).toBe(false);
		expect(calledUrls.some((url) => url.includes('/translate-recipe'))).toBe(true);
		expect(calledUrls.some((url) => url.includes('/embeddings'))).toBe(true);
		expect(mockPrismaRecipeCreate).toHaveBeenCalledWith(
			expect.objectContaining({
				data: expect.objectContaining({
					title: 'Soup',
					healthScore: 71,
				}),
			})
		);
		expect(res.status).toHaveBeenCalledWith(201);
	});

	it('getRecipes returns 401 when unauthenticated', async () => {
		const { controller } = await loadRecipeControllerModule();
		const req = { method: 'GET', originalUrl: '/recipes', user: undefined };
		const res = createMockResponse();

		await controller.getRecipes(req, res);

		expect(res.status).toHaveBeenCalledWith(401);
		expect(res.json).toHaveBeenCalledWith({ error: 'Unauthorized' });
	});

	it('getRecipeById returns mapped recipe when found', async () => {
		const { controller, mockPrismaRecipeFindFirst } = await loadRecipeControllerModule();

		mockPrismaRecipeFindFirst.mockResolvedValue({
			id: 'recipe-1',
			title: 'Pasta',
			instructions: ['Boil water'],
			healthScore: 90,
			imageUrl: 'https://example.com/image.jpg',
			authorId: 'author-1',
			ingredients: [{ ingredient: { name: 'Pasta' } }],
		});

		const req = { method: 'GET', originalUrl: '/recipes/recipe-1', params: { id: 'recipe-1' }, user: { id: 'auth-1' } };
		const res = createMockResponse();

		await controller.getRecipeById(req, res);

		expect(mockPrismaRecipeFindFirst).toHaveBeenCalledWith(
			expect.objectContaining({
				where: { id: 'recipe-1' },
			}),
		);
		expect(res.json).toHaveBeenCalledWith(
			expect.objectContaining({
				id: 'recipe-1',
				title: 'Pasta',
				ingredients: [
					expect.objectContaining({
						name: 'Pasta',
					}),
				],
			})
		);
	});

	it('updateRecipe returns 404 when recipe does not exist', async () => {
		const { controller, mockPrismaRecipeFindFirst } = await loadRecipeControllerModule();

		mockPrismaRecipeFindFirst.mockResolvedValueOnce(null);

		const req = {
			method: 'PUT',
			originalUrl: '/recipes/recipe-1',
			params: { id: 'recipe-1' },
			body: {
				title: 'Updated Pasta',
				instructions: ['Step 1'],
				ingredients: [{ name: 'Pasta' }],
			},
			user: { id: 'auth-1' },
			file: undefined,
		};
		const res = createMockResponse();

		await controller.updateRecipe(req, res);

		expect(res.status).toHaveBeenCalledWith(404);
		expect(res.json).toHaveBeenCalledWith({ error: 'Recipe not found' });
	});

	it('deleteRecipe deletes recipe and returns 204', async () => {
		const {
			controller,
			mockPrismaRecipeFindFirst,
			mockPrismaTransaction,
			mockPrismaRecipeIngredientDeleteMany,
			mockPrismaRecipeDelete,
		} = await loadRecipeControllerModule();

		mockPrismaRecipeFindFirst.mockResolvedValueOnce({ id: 'recipe-1' });

		const req = {
			method: 'DELETE',
			originalUrl: '/recipes/recipe-1',
			params: { id: 'recipe-1' },
			user: { id: 'auth-1' },
		};
		const res = createMockResponse();

		await controller.deleteRecipe(req, res);

		expect(mockPrismaRecipeIngredientDeleteMany).toHaveBeenCalledWith({
			where: { recipeId: 'recipe-1' },
		});
		expect(mockPrismaRecipeDelete).toHaveBeenCalledWith({
			where: { id: 'recipe-1' },
		});
		expect(mockPrismaTransaction).toHaveBeenCalledTimes(1);
		expect(res.status).toHaveBeenCalledWith(204);
		expect(res.send).toHaveBeenCalled();
	});
});
