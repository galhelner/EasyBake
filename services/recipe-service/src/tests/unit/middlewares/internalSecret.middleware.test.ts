import { afterEach, describe, expect, it, jest } from '@jest/globals';

const originalSecret = process.env.INTERNAL_APP_SECRET;

async function loadInternalSecretMiddleware() {
	jest.resetModules();

	const mockLoggerWarn = jest.fn();
	jest.doMock('../../../lib/logger', () => ({
		__esModule: true,
		default: {
			warn: mockLoggerWarn,
		},
	}));

	const mod = await import('../../../middlewares/internalSecret.middleware');
	return { ...mod, mockLoggerWarn };
}

const createMockResponse = () => {
	const res = {
		status: jest.fn(),
		json: jest.fn(),
	};
	res.status.mockReturnValue(res);
	return res;
};

afterEach(() => {
	process.env.INTERNAL_APP_SECRET = originalSecret;
	jest.clearAllMocks();
	jest.resetModules();
});

describe('enforceInternalAppSecret middleware', () => {
	it('returns 401 when X-App-Secret header does not match', async () => {
		process.env.INTERNAL_APP_SECRET = 'top-secret';
		const { enforceInternalAppSecret, mockLoggerWarn } = await loadInternalSecretMiddleware();
		const req = {
			method: 'GET',
			originalUrl: '/recipes',
			header: jest.fn(() => 'wrong-secret'),
		};
		const res = createMockResponse();
		const next = jest.fn();

		enforceInternalAppSecret(req as any, res as any, next);

		expect(res.status).toHaveBeenCalledWith(401);
		expect(res.json).toHaveBeenCalledWith({ error: 'Unauthorized' });
		expect(mockLoggerWarn).toHaveBeenCalled();
		expect(next).not.toHaveBeenCalled();
	});

	it('calls next when X-App-Secret matches', async () => {
		process.env.INTERNAL_APP_SECRET = 'top-secret';
		const { enforceInternalAppSecret } = await loadInternalSecretMiddleware();
		const req = {
			method: 'GET',
			originalUrl: '/recipes',
			header: jest.fn(() => 'top-secret'),
		};
		const res = createMockResponse();
		const next = jest.fn();

		enforceInternalAppSecret(req as any, res as any, next);

		expect(next).toHaveBeenCalled();
		expect(res.status).not.toHaveBeenCalled();
	});
});
