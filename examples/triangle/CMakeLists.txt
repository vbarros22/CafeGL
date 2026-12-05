add_executable(cafegl_triangle main.cpp)
set_target_properties(cafegl_triangle PROPERTIES CXX_STANDARD 17 CXX_STANDARD_REQUIRED ON)
target_link_libraries(cafegl_triangle PRIVATE CafeGL::GL)

# wut_create_rpx comes from the devkitPro WiiU toolchain file.
wut_create_rpx(cafegl_triangle)

install(FILES "${CMAKE_CURRENT_BINARY_DIR}/cafegl_triangle.rpx"
        DESTINATION examples)
