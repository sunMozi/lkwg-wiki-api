package lkwg.wind

import org.mybatis.spring.annotation.MapperScan
import org.springframework.boot.autoconfigure.SpringBootApplication
import org.springframework.boot.runApplication

@SpringBootApplication
@MapperScan("lkwg.wind.mapper")
class LkwgWinkApplication

fun main(args: Array<String>) {
    runApplication<LkwgWinkApplication>(*args)
}
