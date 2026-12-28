export function errorHandler(err, req, res, next) {
  const status = err.statusCode || 500;
  res.status(status).json({
    error: err.message || "Gabim i brendshem i serverit.",
    ...(err.details ? { details: err.details } : {})
  });
}
