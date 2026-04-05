package lkwg.wind.exception

/** 参数/业务校验失败，对齐旧项目 `WrongParamException`。 */
class WrongParamException(
    message: String,
) : RuntimeException(message)
