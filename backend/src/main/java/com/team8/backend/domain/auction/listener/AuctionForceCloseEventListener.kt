package com.team8.backend.domain.auction.listener

import com.team8.backend.domain.auction.event.AuctionForceCloseEvent
import com.team8.backend.domain.auction.facade.AuctionFacade
import org.slf4j.LoggerFactory
import org.springframework.context.event.EventListener
import org.springframework.scheduling.annotation.Async
import org.springframework.stereotype.Component

@Component
class AuctionForceCloseEventListener(
    private val auctionFacade: AuctionFacade,
) {
    private val log = LoggerFactory.getLogger(AuctionForceCloseEventListener::class.java)

    @Async
    @EventListener
    fun handleForceClose(event: AuctionForceCloseEvent) {
        log.info("지연 평가로 인한 경매 {}번 강제 마감 이벤트 수신", event.auctionId)
        try {
            auctionFacade.closeAuction(event.auctionId)
        } catch (e: Exception) {
            log.error("경매 {}번 지연 평가 강제 마감 중 오류 발생", event.auctionId, e)
        }
    }
}
