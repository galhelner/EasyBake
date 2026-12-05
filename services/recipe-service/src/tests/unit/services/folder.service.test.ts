import { afterEach, describe, expect, it, jest } from '@jest/globals';

async function loadFolderService() {
	jest.resetModules();

	const mockUserFindUnique = jest.fn();
	const mockUserCreate = jest.fn();
	const mockFolderFindFirst = jest.fn();
	const mockFolderFindMany = jest.fn();
	const mockFolderFindUnique = jest.fn();
	const mockFolderCreate = jest.fn();
	const mockFolderUpdate = jest.fn();
	const mockFolderUpdateMany = jest.fn();
	const mockFolderDelete = jest.fn();
	const mockRecipeDeleteMany = jest.fn();
	const mockRecipeUpdateMany = jest.fn();

	jest.doMock('../../../lib/prismaClient', () => ({
		__esModule: true,
		default: {
			user: {
				findUnique: mockUserFindUnique,
				create: mockUserCreate,
			},
			folder: {
				findFirst: mockFolderFindFirst,
				findMany: mockFolderFindMany,
				findUnique: mockFolderFindUnique,
				create: mockFolderCreate,
				update: mockFolderUpdate,
				updateMany: mockFolderUpdateMany,
				delete: mockFolderDelete,
			},
			recipe: {
				deleteMany: mockRecipeDeleteMany,
				updateMany: mockRecipeUpdateMany,
			},
		},
	}));

	const service = await import('../../../services/folder.service');
	return {
		service,
		mockUserFindUnique,
		mockFolderFindFirst,
		mockFolderFindMany,
		mockFolderFindUnique,
		mockFolderCreate,
		mockFolderUpdate,
		mockFolderUpdateMany,
		mockFolderDelete,
		mockRecipeDeleteMany,
		mockRecipeUpdateMany,
	};
}

afterEach(() => {
	jest.clearAllMocks();
	jest.resetModules();
});

describe('folder.service', () => {
	it('creates a folder for an existing user', async () => {
		const { service, mockUserFindUnique, mockFolderCreate } = await loadFolderService();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockFolderCreate as any).mockResolvedValue({ id: 'folder-1', name: 'Desserts', userId: 'user-1', parentId: null });

		const result = await service.createFolder({ authId: 'auth-1', name: 'Desserts' });

		expect(mockFolderCreate).toHaveBeenCalledWith({
			data: { name: 'Desserts', userId: 'user-1', parentId: null },
		});
		expect(result.id).toBe('folder-1');
	});

	it('throws 400 when setting a folder parent to itself', async () => {
		const { service, mockUserFindUnique, mockFolderFindFirst } = await loadFolderService();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockFolderFindFirst as any).mockResolvedValue({ id: 'folder-1', userId: 'user-1', parentId: null });

		await expect(
			service.updateFolder({ authId: 'auth-1', id: 'folder-1', parentId: 'folder-1' }),
		).rejects.toMatchObject({ statusCode: 400, message: 'Cannot set parent to itself' });
	});

	it('throws 400 when moving a folder to its own descendant', async () => {
		const { service, mockUserFindUnique, mockFolderFindFirst, mockFolderFindUnique } = await loadFolderService();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockFolderFindFirst as any)
			.mockResolvedValueOnce({ id: 'folder-1', userId: 'user-1', parentId: null })
			.mockResolvedValueOnce({ id: 'folder-2', userId: 'user-1', parentId: 'folder-1' });
		(mockFolderFindUnique as any).mockResolvedValue({ parentId: 'folder-1' });

		await expect(
			service.updateFolder({ authId: 'auth-1', id: 'folder-1', parentId: 'folder-2' }),
		).rejects.toMatchObject({ statusCode: 400, message: 'Cannot move folder to its own descendant' });
	});

	it('purges descendant recipes when deleteFolder is called with purge=true', async () => {
		const {
			service,
			mockUserFindUnique,
			mockFolderFindFirst,
			mockFolderFindMany,
			mockRecipeDeleteMany,
			mockFolderDelete,
		} = await loadFolderService();
		(mockUserFindUnique as any).mockResolvedValue({ id: 'user-1' });
		(mockFolderFindFirst as any).mockResolvedValue({ id: 'folder-1', userId: 'user-1', parentId: null });
		(mockFolderFindMany as any)
			.mockResolvedValueOnce([{ id: 'folder-2' }])
			.mockResolvedValueOnce([]);

		await service.deleteFolder('auth-1', 'folder-1', true);

		expect(mockRecipeDeleteMany).toHaveBeenCalledWith({
			where: { folderId: { in: ['folder-1', 'folder-2'] } },
		});
		expect(mockFolderDelete).toHaveBeenCalledWith({ where: { id: 'folder-1' } });
	});
});
