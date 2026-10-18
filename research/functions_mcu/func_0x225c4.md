# func_0x225c4

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800225c4) | `0x000225c4` |
| code size | 18 B |
| region | code I (USART3 protocol 0x1e480/0x1e9e0/0x1f600/0x1f6b4, HAL_UART_Transmit 0x23188, motor TIM1 0x22a48-0x22fac, ADC 0x1a31c/0x1e298) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x40021000 - peripheral (r2)

## Calls (callees)

- 0x225ce (b, outside function list)

## Callers (callers / xrefs)

- `func_0x225f4` (bl @0x0002263a)
- `func_0x225f4` (bl @0x00022684)
- `func_0x225f4` (bl @0x000226c6)
- `func_0x225f4` (bl @0x00022708)
- `func_0x225f4` (bl @0x00022710)
- `func_0x225f4` (bl @0x0002275c)
- `func_0x225f4` (bl @0x00022792)


## Disassembly

```asm
  225c4:  ldr r2, [pc, #0x10]               -> peripheral
  225c6:  cmp r1, #1                        
  225c8:  ldr r1, [r2]                      
  225ca:  beq #0x225d2                      
  225cc:  bics r1, r0                       
  225ce:  str r1, [r2]                      
  225d0:  bx lr                             
  225d2:  orrs r1, r0                       
  225d4:  b #0x225ce                        -> 0x225ce (outside function list)
  ; --- literal pool @0x225d8 (1 words) - OUTSIDE function bounds ---
  225d8:  .word 0x40021000  ; peripheral
```
