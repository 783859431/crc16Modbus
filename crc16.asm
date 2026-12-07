;****************************
;*  Author: LZY             *
;*  Date: 2025/4/20         *   
;*                          *
;****************************
.386
.model flat,stdcall
option casemap:none 
include     windows.inc 
;include     user32.inc
;includelib  user32.lib
include     kernel32.inc
includelib  kernel32.lib
includelib  msvcrt.lib
;includelib  ucrt.lib


.data 
CRC16_Table dw 256 dup(0);存放crc校验表
crcResult db 16 dup(0);存放crc校验结果
message db '1234567890abcdefghijklmnopqrstuvwxyz',0
cmd db 'pause',0      ;调用cmd指令
fmt db '%04hx',0      ;格式化字符
nextline db 10        ;换行符
stdout dd ?           ;标准输出流句柄
bytesWritten dd ?     ;字节数


.stack 1024           ;分配1024作为程序堆栈
;ExitProcess proto,   dwExitCode: dword
EXTERN sprintf:NEAR   ;导入sprintf外部函数
EXTERN system:NEAR    ;导入system函数



.code 
CRC16_CAL_TABLE PROC ;生成CRC校验表
	push ebx
	push ecx
	push edx            ;保存现场
	lea eax,CRC16_Table ;获取表的首地址
	xor ebx,ebx         ;清零
	xor edx,edx         ;清零
	jmp con1            ;进入循环
count1:
	inc ebx
con1:
	cmp ebx,256         ;一个字节只能保存0-256，如果超过256就退出循环
	jge DONE
	mov edx,ebx         ;edx暂存当前索引
    xor ecx,ecx         
	jmp con2
count2:
	inc ecx             ;ecx+=1;
con2:
	cmp ecx,8           ;一个字节八位，超过8就跳出循环
	jge save_val
	test dx,1h          ;判断字节最低位是否为1
	jz if_zero
	shr dx,1            ;如果是1,右移一位
	xor dx,0A001h       ;异或上多项式
	jmp count2
if_zero:
	shr dx,1            ;如果是0,右移一位
	jmp count2
save_val:
	mov word ptr[eax+2*ebx],dx
	jmp count1
DONE:
	pop edx
	pop ecx
	pop ebx
	ret
CRC16_CAL_TABLE ENDP

PrintCRCTable PROC
	push ebx
	push ecx
	push edx
	push ebp
	mov ebp,esp
	sub esp,10h
	lea eax,CRC16_Table
	mov dword ptr[ebp-4],0
	mov dword ptr[ebp-8],0
	xor ebx,ebx
	xor edx,edx
	jmp con1
count1:
	mov ebx,[ebp-4]
	inc ebx
	mov [ebp-4],ebx
con1:
	mov ebx,[ebp-4]
	cmp ebx,32
	jge DONE
	mov dword ptr[ebp-8],0
	jmp con2
count2:
	mov ecx,[ebp-8]
	inc ecx
	mov [ebp-8],ecx
con2:
	mov ecx,[ebp-8]
	cmp ecx,8
	jge printNextLine
	mov edx,ebx
	shl edx,3
	add edx,ecx
	shl edx,1
	lea eax,CRC16_Table
	add edx,eax
	mov dx,word ptr[edx]
	and edx,0ffffh
	push edx
	lea  edx,fmt
	push edx
	lea  edx,crcResult
	push edx
	call sprintf
	add esp,12
	invoke WriteConsole, stdout, addr crcResult, 16, addr bytesWritten, 0
	jmp count2
printNextLine:
	invoke WriteConsole, stdout, addr nextline, 1, addr bytesWritten, 0
	jmp count1
DONE:
	add esp,10h
	pop ebp
	pop edx
	pop ecx
	pop ebx
	ret
PrintCRCTable ENDP

CRC16_MODBUS PROC
	push ebp
	push ebx
	mov ebp,esp
	sub esp,20h
	xor eax,eax
	xor ebx,ebx
	mov ecx,[ebp+0ch];校验的数据
	mov edx,[ebp+10h];数据长度
	mov ax,0ffffh
while_start:
	cmp edx,0
	jle crc_16_end
	mov bl,byte ptr[ecx];读取一个字节
	mov bh,0;
	xor bx,ax;a ^ 0xffff &0x00ff
	and bx,00ffh
	lea ebx,[CRC16_Table+ebx*2]
	mov bx,word ptr[ebx]
	and ebx,0ffffh
	shr ax,8
	xor ax,bx
	dec edx
	inc ecx
	jmp while_start
crc_16_end:
	add esp,20h
	pop ebx
	pop ebp
	ret
CRC16_MODBUS ENDP

main proc
push STD_OUTPUT_HANDLE
call GetStdHandle
mov stdout,eax
call CRC16_CAL_TABLE
push 10
lea eax,message
push eax
call CRC16_MODBUS
add esp,8 ;平衡堆栈
push eax
lea  eax,fmt
push eax
lea  eax,crcResult
push eax
call sprintf
add esp,0ch ;平衡堆栈
invoke WriteConsole, stdout, addr message, 10, addr bytesWritten, 0
invoke WriteConsole, stdout, addr crcResult, sizeof crcResult, addr bytesWritten, 0
call PrintCRCTable
lea eax,cmd
push eax
call system
add esp,4 ;平衡堆栈
main endp

END

table dw 
00000h,0c0c1h,0c181h,00140h,0c301h,003c0h,00280h,0c241h
0c601h,006c0h,00780h,0c741h,00500h,0c5c1h,0c481h,00440h
0cc01h,00cc0h,00d80h,0cd41h,00f00h,0cfc1h,0ce81h,00e40h
00a00h,0cac1h,0cb81h,00b40h,0c901h,009c0h,00880h,0c841h
0d801h,018c0h,01980h,0d941h,01b00h,0dbc1h,0da81h,01a40h
01e00h,0dec1h,0df81h,01f40h,0dd01h,01dc0h,01c80h,0dc41h
01400h,0d4c1h,0d581h,01540h,0d701h,017c0h,01680h,0d641h
0d201h,012c0h,01380h,0d341h,01100h,0d1c1h,0d081h,01040h
0f001h,030c0h,03180h,0f141h,03300h,0f3c1h,0f281h,03240h
03600h,0f6c1h,0f781h,03740h,0f501h,035c0h,03480h,0f441h
03c00h,0fcc1h,0fd81h,03d40h,0ff01h,03fc0h,03e80h,0fe41h
0fa01h,03ac0h,03b80h,0fb41h,03900h,0f9c1h,0f881h,03840h
02800h,0e8c1h,0e981h,02940h,0eb01h,02bc0h,02a80h,0ea41h
0ee01h,02ec0h,02f80h,0ef41h,02d00h,0edc1h,0ec81h,02c40h
0e401h,024c0h,02580h,0e541h,02700h,0e7c1h,0e681h,02640h
02200h,0e2c1h,0e381h,02340h,0e101h,021c0h,02080h,0e041h
0a001h,060c0h,06180h,0a141h,06300h,0a3c1h,0a281h,06240h
06600h,0a6c1h,0a781h,06740h,0a501h,065c0h,06480h,0a441h
06c00h,0acc1h,0ad81h,06d40h,0af01h,06fc0h,06e80h,0ae41h
0aa01h,06ac0h,06b80h,0ab41h,06900h,0a9c1h,0a881h,06840h
07800h,0b8c1h,0b981h,07940h,0bb01h,07bc0h,07a80h,0ba41h
0be01h,07ec0h,07f80h,0bf41h,07d00h,0bdc1h,0bc81h,07c40h
0b401h,074c0h,07580h,0b541h,07700h,0b7c1h,0b681h,07640h
07200h,0b2c1h,0b381h,07340h,0b101h,071c0h,07080h,0b041h
05000h,090c1h,09181h,05140h,09301h,053c0h,05280h,09241h
09601h,056c0h,05780h,09741h,05500h,095c1h,09481h,05440h
09c01h,05cc0h,05d80h,09d41h,05f00h,09fc1h,09e81h,05e40h
05a00h,09ac1h,09b81h,05b40h,09901h,059c0h,05880h,09841h
08801h,048c0h,04980h,08941h,04b00h,08bc1h,08a81h,04a40h
04e00h,08ec1h,08f81h,04f40h,08d01h,04dc0h,04c80h,08c41h
04400h,084c1h,08581h,04540h,08701h,047c0h,04680h,08641h
08201h,042c0h,04380h,08341h,04100h,081c1h,08081h,04040h


;CRC16_MODBUS_TABLE
;{
	;0x0000,0xc0c1,0xc181,0x0140,0xc301,0x03c0,0x0280,0xc241
	;0xc601,0x06c0,0x0780,0xc741,0x0500,0xc5c1,0xc481,0x0440
	;0xcc01,0x0cc0,0x0d80,0xcd41,0x0f00,0xcfc1,0xce81,0x0e40
	;0x0a00,0xcac1,0xcb81,0x0b40,0xc901,0x09c0,0x0880,0xc841
	;0xd801,0x18c0,0x1980,0xd941,0x1b00,0xdbc1,0xda81,0x1a40
	;0x1e00,0xdec1,0xdf81,0x1f40,0xdd01,0x1dc0,0x1c80,0xdc41
	;0x1400,0xd4c1,0xd581,0x1540,0xd701,0x17c0,0x1680,0xd641
	;0xd201,0x12c0,0x1380,0xd341,0x1100,0xd1c1,0xd081,0x1040
	;0xf001,0x30c0,0x3180,0xf141,0x3300,0xf3c1,0xf281,0x3240
	;0x3600,0xf6c1,0xf781,0x3740,0xf501,0x35c0,0x3480,0xf441
	;0x3c00,0xfcc1,0xfd81,0x3d40,0xff01,0x3fc0,0x3e80,0xfe41
	;0xfa01,0x3ac0,0x3b80,0xfb41,0x3900,0xf9c1,0xf881,0x3840
	;0x2800,0xe8c1,0xe981,0x2940,0xeb01,0x2bc0,0x2a80,0xea41
	;0xee01,0x2ec0,0x2f80,0xef41,0x2d00,0xedc1,0xec81,0x2c40
	;0xe401,0x24c0,0x2580,0xe541,0x2700,0xe7c1,0xe681,0x2640
	;0x2200,0xe2c1,0xe381,0x2340,0xe101,0x21c0,0x2080,0xe041
	;0xa001,0x60c0,0x6180,0xa141,0x6300,0xa3c1,0xa281,0x6240
	;0x6600,0xa6c1,0xa781,0x6740,0xa501,0x65c0,0x6480,0xa441
	;0x6c00,0xacc1,0xad81,0x6d40,0xaf01,0x6fc0,0x6e80,0xae41
	;0xaa01,0x6ac0,0x6b80,0xab41,0x6900,0xa9c1,0xa881,0x6840
	;0x7800,0xb8c1,0xb981,0x7940,0xbb01,0x7bc0,0x7a80,0xba41
	;0xbe01,0x7ec0,0x7f80,0xbf41,0x7d00,0xbdc1,0xbc81,0x7c40
	;0xb401,0x74c0,0x7580,0xb541,0x7700,0xb7c1,0xb681,0x7640
	;0x7200,0xb2c1,0xb381,0x7340,0xb101,0x71c0,0x7080,0xb041
	;0x5000,0x90c1,0x9181,0x5140,0x9301,0x53c0,0x5280,0x9241
	;0x9601,0x56c0,0x5780,0x9741,0x5500,0x95c1,0x9481,0x5440
	;0x9c01,0x5cc0,0x5d80,0x9d41,0x5f00,0x9fc1,0x9e81,0x5e40
	;0x5a00,0x9ac1,0x9b81,0x5b40,0x9901,0x59c0,0x5880,0x9841
	;0x8801,0x48c0,0x4980,0x8941,0x4b00,0x8bc1,0x8a81,0x4a40
	;0x4e00,0x8ec1,0x8f81,0x4f40,0x8d01,0x4dc0,0x4c80,0x8c41
	;0x4400,0x84c1,0x8581,0x4540,0x8701,0x47c0,0x4680,0x8641
	;0x8201,0x42c0,0x4380,0x8341,0x4100,0x81c1,0x8081,0x4040
;}

;--------------------------------------------------------------------------------------------------------|
;_-_-___----___---___---___----___-----_-----__--_--_-_-_-_-__-_-_-__-_-_-_-_-_-_-_-_--_-_-___----___---___---___----___-----_-----__--_--_-_-_-_-__-_-_-__-_-_-_-_-_-_-_-_--_
;01010001111000111000111000111100011111011111001101101010101001010100101010101010101011010100011110001110001110001111000111110111110011011010101010010101001010101010101010110

;uint16_t Modbus_CRC16(const uint8_t *data, uint16_t length)
;{
;    uint16_t crc = 0xFFFF;
;    for (uint16_t i = 0; i < length; i++)
;    {
;        crc ^= data[i]; // 与当前字节异或
;        for (uint8_t j = 0; j < 8; j++)
;        {
;            if (crc & 0x0001)
;                crc = (crc >> 1) ^ 0xA001; // 如果最低位为1，右移后异或多项式
;            else
;                crc >>= 1; // 否则直接右移
;        }
;    }
;    return crc;
;}


;;void ss(char* data , int len )
;;{
;;
;;	int crc = 0xffff;
;;	
;;	
;;	for(int i=0;i<len;i++)
;;	{
;;	   crc^= data[i];
;;	   
;;	   for(int j=0;j<8;j++)
;;	   {
;;	      if(crc&0x0001)
;;		  {
;;		    crc = (crc>>1)^0xA001;
;;		  }else{
;;		    crc>>=1;
;;		  }
;;	   }
;;	
;;	}
;;	return crc;
;;}


void ss(char* data , int len)
{

	int crc = 0xffff;
	for(int i=0;i<len;i++)
	{
		index= (data[i]^crc)&0xff;
		crc =(crc>>8)^table[index]
	}
	return crc;
}






































































































































































































































































































































































































































































































































































































































































































;1011 0000 0000 0000
;1010 0000 0000 0001
;0001 0000 0000 0001 


;1|0|1|1|0|0|1|1|0|0|00
;1|1|0|0|1| | | | | |
; |1|1|1|1|0| | | | |
; |1|1|0|0|1| | | | |
; | | |1|1|1|1|1| | |
; | | |1|1|0|0|1| | |
; | | | | |1|1|0|0|0|
; | | | | |1|1|0|0|1|
; | | | | | | | |0|1|00