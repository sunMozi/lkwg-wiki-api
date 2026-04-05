package lkwg.wind.common.api

data class ApiResponse<T>(
    val code: Int = 200,
    val message: String = "ok",
    val data: T? = null,
    val currentTimeMillis: Long = System.currentTimeMillis(),
) {
    companion object {
        fun <T> success(data: T): ApiResponse<T> = ApiResponse(data = data)

        fun <T> failure(code: Int, message: String): ApiResponse<T> =
            ApiResponse(code = code, message = message, data = null)
    }
}
