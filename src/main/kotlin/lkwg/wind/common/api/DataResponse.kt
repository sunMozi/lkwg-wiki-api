package lkwg.wind.common.api

import com.fasterxml.jackson.annotation.JsonValue


class DataResponse private constructor(
    private val map: LinkedHashMap<String, Any?> = LinkedHashMap(),
) {
    companion object {
        @JvmStatic
        fun create(): DataResponse = DataResponse()
    }

    fun put(
        key: String,
        value: Any?,
    ): DataResponse {
        map[key] = value
        return this
    }

    fun putAll(values: Map<String, Any?>): DataResponse {
        map.putAll(values)
        return this
    }

    @JsonValue
    fun asMap(): Map<String, Any?> = map
}
