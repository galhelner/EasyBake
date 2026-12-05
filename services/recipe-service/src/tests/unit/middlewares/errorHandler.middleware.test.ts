import { afterEach, describe, expect, it, jest } from '@jest/globals';

async function loadErrorHandlerModule() {
	jest.resetModules();

	const mockLoggerError = jest.fn();
	jest.doMock('../../../lib/logger', () => ({
		__esModule: true,
		default: {
			error: mockLoggerError,
		},
	}));

	const mod = await import('../../../middlewares/errorHandler.middleware');
	const { AppError } = await import('../../../utils/errors');
	return { ...mod, AppError, mockLoggerError };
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
	jest.clearAllMocks();
	jest.resetModules();
});

describe('errorHandler middleware', () => {
	it('maps AppError to its statusCode and message without logging an error', async () => {
		const { errorHandler, AppError, mockLoggerError } = await loadErrorHandlerModule();
		const res = createMockResponse();

		errorHandler(new AppError(404, 'Recipe not found'), {} as any, res as any, jest.fn());

		expect(res.status).toHaveBeenCalledWith(404);
		expect(res.json).toHaveBeenCalledWith({ error: 'Recipe not found' });
		expect(mockLoggerError).not.toHaveBeenCalled();
	});

	it('logs InternalServerError and responds with 500 and fallback message', async () => {
		const { errorHandler, InternalServerError, mockLoggerError } = await loadErrorHandlerModule();
		const res = createMockResponse();

		errorHandler(
			new InternalServerError('Failed to create recipe', new Error('DB connection lost')),
			{} as any,
			res as any,
			jest.fn(),
		);

		expect(mockLoggerError).toHaveBeenCalledWith('Failed to create recipe: DB connection lost');
		expect(res.status).toHaveBeenCalledWith(500);
		expect(res.json).toHaveBeenCalledWith({ error: 'Failed to create recipe' });
	});

	it('forwardError calls next when provided', async () => {
		const { forwardError, AppError } = await loadErrorHandlerModule();
		const next = jest.fn();
		const err = new AppError(400, 'Bad input');

		forwardError(err, {} as any, createMockResponse() as any, next, 'Fallback');

		expect(next).toHaveBeenCalledWith(err);
	});
});
