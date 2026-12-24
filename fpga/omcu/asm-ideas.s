0001067c <_Z24uart_putchar_nonblockingc (UART* uart = a0, char c = a1)>:
   lw    a2, 0(a0)             /* a2 = uart->STATUS */
   test  a2, #UART_STATUS_TXE  /* if (a2 == UART_STATUS_TXE) ... (using (imm_mask << shamt)) */
   sbset a1, 8(a0)             /*    uart->TXDR = a1; a0 = 1 
                                  else                a0 = 0 */
   ret



0001067c <_Z24uart_putchar_nonblockingc (char c = a0)>:
   lua   a1, #(UART_BASE_ADDR & 0xFFFF'F000)
   lw    a2, imm12(a1)          /* a2 = uart->STATUS */
   test  a2, #UART_STATUS_TXE   /* if (a2 == UART_STATUS_TXE) ... (using (imm_mask << shamt)) */
   sbset a0, imm12(a1)         /*    uart->TXDR = a0; a0 = 1 
                                   else               a0 = 0 */
   ret

```
   if (UART->STATUS & UART_STATUS_TXE) {
      UART->TXDR = c;
      return 1;
   }
   return 0;
```


```
typedef struct {
    volatile uint8_t* buffer;
    volatile size_t buffer_size;
    volatile size_t write_index;
    volatile size_t read_index;
} ringbuf_t;


/* RV32I, GCC -O3 */
bool ringbuf_enqueue(ringbuf_t* ringbuf, uint8_t data) {
   10868:	00452703          	lw	a4,4(a0)
   1086c:	00852603          	lw	a2,8(a0)
   10870:	00050793          	mv	a5,a0
   10874:	00c52503          	lw	a0,12(a0)
   10878:	00160693          	addi	a3,a2,1
   1087c:	00e6b733          	sltu	a4,a3,a4
   10880:	40e00733          	neg	a4,a4
   10884:	00e6f6b3          	and	a3,a3,a4
   10888:	00d50e63          	beq	a0,a3,108a4 <ringbuf_enqueue(ringbuf_t*, unsigned char)+0x3c>
   1088c:	0007a703          	lw	a4,0(a5)
   10890:	00100513          	li	a0,1
   10894:	00c70733          	add	a4,a4,a2
   10898:	00b70023          	sb	a1,0(a4)
   1089c:	00d7a423          	sw	a3,8(a5)
   108a0:	00008067          	ret
   108a4:	00000513          	li	a0,0
   108a8:	00008067          	ret


/* Hypothetical ISA with instructions for SPSC queue acceleration */
bool ringbuf_enqueue(ringbuf_t* ringbuf, uint8_t data) {
    lw	    t0, 0(a0)
    lw	    t1, 4(a0)
    lw	    t2, 8(a0)
    lw	    t3, 12(a0)
    incm    t4, t2, t1      /* t4 = ((t2 + 1) == t1) ? 0 : (t2 + 1) */
    neq     t4, t3          /* if (increment_wrapping(write_index) != read_index) */
    sb_if   a1, [t0, t2]    /* if (predicate) { buffer[write_index] = data; res = 1;} else {res = 0;} */
    sw_if   t4, 8(a0)       /* if (predicate) { save new write_index } */
    ret     #2, #0          /* return (predicate) ? 2 : 0; ex: enum {RESULT_FAIL, RESULT_PEND, RESULT_SUCCESS}*/
```


/* Seqlock Exercise */

typedef struct {
    volatile uint32_t value0;
    volatile uint32_t value1;
    volatile uint32_t value2;
    volatile uint32_t sequence;
} shared_state_t;

bool shared_state_snapshot(const shared_state_t* src, uint32_t* dst) {
    uint32_t seq0 = src->sequence;

    if (seq0 & 1)
        return false;

    READ_BARRIER();

    uint32_t a = src->value0;
    uint32_t b = src->value1;
    uint32_t c = src->value2;

    READ_BARRIER();

    uint32_t seq1 = src->sequence;

    if (seq0 != seq1)
        return false;

    dst[0] = a;
    dst[1] = b;
    dst[2] = c;

    return true;
}

/*
 * bool shared_state_snapshot(const shared_state_t* src, uint32_t* dst)
 *
 * a0 = src
 * a1 = dst
 *
 * Returns:
 *   a0 = 1: successful snapshot
 *   a0 = 0: snapshot invalid
 *
 * dst remains unchanged on failure.
 */
shared_state_snapshot:
    /* Read initial sequence */
    lw      t0, 0(a0)

    /* Reject odd sequence */
    andi    t1, t0, 1
    bne     t1, zero, .Lfail

    /* Order sequence read before payload reads */
    fence   r, r

    /* Read snapshot */
    lw      t2, 4(a0)
    lw      t3, 8(a0)
    lw      t4, 12(a0)

    /* Order payload reads before final sequence read */
    fence   r, r

    /* Check sequence again */
    lw      t5, 0(a0)
    bne     t0, t5, .Lfail

    /* Snapshot is valid: copy to destination */
    sw      t2, 0(a1)
    sw      t3, 4(a1)
    sw      t4, 8(a1)

    /* Return success */
    addi    a0, zero, 1
    jalr    zero, 0(ra)

.Lfail:
    addi    a0, zero, 0
    jalr    zero, 0(ra)



shared_state_snapshot:
    /* Read initial sequence */
    lw      t0, 0(a0)

    /* Reject odd sequence */
    is_clr  t1, t0, 1
    ret_ifn #0          /* return if !(predicate) */

    /* Read snapshot */
    lw.f    t2, 4(a0)   /* load word, with 'fence' metadata bit set */
    lw      t3, 8(a0)
    lw      t4, 12(a0)

    /* Check sequence again */
    lw      t5, 0(a0)
    is_eq   t5, t0
    ret_ifn #0

    /* Snapshot is valid: copy to destination */
    sw      t2, 0(a1)
    sw      t3, 4(a1)
    sw      t4, 8(a1)
    ret     #1


shared_state_snapshot:
    lw          t0, 12(a0)
    ret_bitset  t0, #1, #0       /* return 0 if sequence is odd */

    /* Read all four words */
    lw.4    {t1,t2,t3,t4}, 0(a0)
    bne     t0, t4, .shared_state_snapshot

    /* copy and return success */
    sw.3    {t1, t2, t3}, 0(a1)
    ret     #1




/*
 * uint32_t bitmap_alloc(_Atomic uint32_t* bitmap)
 *
 * a0 = bitmap pointer
 *
 * Returns:
 *   a0 = one-hot mask for allocated resource
 *   a0 = 0 if allocation failed
 *
 * Requires RV32A.
 *
 * Successful allocation uses acquire/release
 * atomic ordering.
 */
bitmap_alloc:
.Lretry:
    /* Load bitmap with reservation */
    lr.w.aq t0, (a0)
    ret_eq  t0, zero, 0

    /* Isolate lowest set bit, then clear it from the map */
    lsb     t1, t0
    clr     t0, t1

    /* Store against reservation and return on success, else retry */
    sc.w.rl t3, t0, (a0)    /* t3 = 0 if store succeeds, else 1 */
    ret_eq  t3, zero, 1
    b       .Lretry


/*
 * uint32_t bitmap_alloc(_Atomic uint32_t* bitmap)
 *
 * a0 = bitmap pointer
 *
 * Returns:
 *   a0 = one-hot mask for allocated resource
 *   a0 = 0 if allocation failed
 *
 * Requires RV32A.
 *
 * Successful allocation uses acquire/release
 * atomic ordering.
 */

bitmap_alloc:

.Lretry:

    /* Load bitmap with reservation */
    lr.w.aq t0, (a0)

    /* No available resources? */
    beq     t0, zero, .Lempty

    /* Compute -old */
    sub     t1, zero, t0

    /* Isolate lowest set bit */
    and     t1, t1, t0

    /* Clear allocated bit */
    xor     t2, t0, t1

    /* Attempt atomic update */
    sc.w.rl t3, t2, (a0)

    /* Retry if reservation was lost */
    bne     t3, zero, .Lretry

    /* Return allocated bit */
    addi    a0, t1, 0
    jalr    zero, 0(ra)

.Lempty:
    addi    a0, zero, 0
    jalr    zero, 0(ra)







/*
 * uint32_t uart_rx_drain(uintptr_t uart_base, uint8_t* dst, uint32_t capacity)
 *
 * a0 = UART base address
 * a1 = destination buffer
 * a2 = maximum bytes to read
 *
 * Returns:
 *   a0 = number of bytes transferred
 *
 * UART_STATUS = +0
 * UART_RXDATA = +4
 * RX_READY    = bit 0
 */
uart_rx_drain:
    /* count = 0 */
    addi    t0, zero, 0

.Lloop:
    ret_eq  t0, a2, t0  /* if (t0 == a2) {return t0;}   (jalr hardcoded to $ra ?) */

    /* Read UART status */
    lw      t1, 0(a0)
    andi    t1, t1, 1
    ret_eq  t1, zero, t0

    /* Consume one byte from RX FIFO */
    lb      t2, 4(a0)
    sb      t2, [a1, t0]
    add     t0, t0, 1
    b       .Lloop





uart_rx_drain:
    /* count = 0 */
    addi    t0, zero, 0

    /* Check for zero capacity */
    beq     a2, zero, .Ldone

.Lloop:
    /* Read UART status */
    lw      t1, 0(a0)

    /* Check RX_READY */
    andi    t1, t1, 1
    beq     t1, zero, .Ldone

    /* Consume one byte from RX FIFO */
    lw      t2, 4(a0)

    /* Write byte into destination */
    sb      t2, 0(a1)

    /* Advance destination pointer */
    addi    a1, a1, 1

    /* Increment count */
    addi    t0, t0, 1

    /* Continue until capacity reached */
    bltu    t0, a2, .Lloop

.Ldone:
    /* Return count */
    addi    a0, t0, 0
    jalr    zero, 0(ra)




semaphore_acquire:
    lwrx    t0, 0(a0)
    ret_eq  t0, zero
    addi    t0, t0, -1
    stcx    t0, 0(a0)

