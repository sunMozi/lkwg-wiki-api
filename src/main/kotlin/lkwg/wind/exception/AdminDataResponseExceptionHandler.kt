package lkwg.wind.exception

import lkwg.wind.common.api.DataResponse
import org.springframework.dao.DuplicateKeyException
import org.springframework.web.bind.annotation.ExceptionHandler
import org.springframework.web.bind.annotation.RestControllerAdvice

/**
 * 管理端控制器抛出的业务异常统一转为扁平 [DataResponse]（含 errno / error），避免各 Controller 重复 try/catch。
 */
@RestControllerAdvice(basePackages = ["lkwg.wind.controller.admin"])
class AdminDataResponseExceptionHandler {
    @ExceptionHandler(NotExistsException::class)
    fun notExists(e: NotExistsException): DataResponse =
        DataResponse.create().put("errno", 404).put("error", e.message ?: "资源不存在")

    @ExceptionHandler(WrongParamException::class)
    fun wrongParam(e: WrongParamException): DataResponse =
        DataResponse.create().put("errno", 400).put("error", e.message ?: "参数错误")

    @ExceptionHandler(DuplicateKeyException::class)
    fun duplicateKey(): DataResponse =
        DataResponse.create().put("errno", 400).put("error", "slug 已存在")
}
