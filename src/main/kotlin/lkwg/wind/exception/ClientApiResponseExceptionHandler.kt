package lkwg.wind.exception

import lkwg.wind.common.api.ApiResponse
import org.springframework.web.bind.annotation.ExceptionHandler
import org.springframework.web.bind.annotation.RestControllerAdvice

/** C 端业务异常统一为 [ApiResponse]，避免各 Controller 分支处理 404/400 */
@RestControllerAdvice(basePackages = ["lkwg.wind.controller.client"])
class ClientApiResponseExceptionHandler {
    @ExceptionHandler(NotExistsException::class)
    fun notExists(e: NotExistsException): ApiResponse<Nothing?> =
        ApiResponse.failure(404, e.message ?: "资源不存在")

    @ExceptionHandler(WrongParamException::class)
    fun wrongParam(e: WrongParamException): ApiResponse<Nothing?> =
        ApiResponse.failure(400, e.message ?: "参数错误")
}
